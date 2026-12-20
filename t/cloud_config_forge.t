#!/usr/bin/env perl
# Coverage for the forge pieces of the cloud-config hook. The hook builds a
# network for each forge feature that is on (valkey-service, redis-service,
# rabbitmq-service, postgresql-service, mariadb-service, kubernetes-service,
# pxc-service, patroni-service), and two forge vm_types, default and small.
# The test stubs the Genesis helpers the hook calls, runs perform, and inspects the
# cloud config it hands to build_cloud_config.
#
# Needs the real genesis Perl library on GENESIS_LIB or ~/.genesis/lib.

use v5.20;
use warnings;
use FindBin;
use Test::More;

require "$FindBin::Bin/../hooks/cloud-config.pm";

my $pkg = 'Genesis::Hook::CloudConfig::Blacksmith';

my (%features, %lookups, @network_calls, $built);
my $iaas = 'pve';
{
	no strict 'refs';
	no warnings 'redefine', 'once';
	*{"${pkg}::completed"}     = sub { 0 };
	*{"${pkg}::done"}          = sub { 1 };
	*{"${pkg}::want_feature"}  = sub { $features{$_[1]} ? 1 : 0 };
	*{"${pkg}::cpi_enabled"}   = sub { 0 };
	*{"${pkg}::az_cloud_properties"}       = sub { {} };
	*{"${pkg}::network_reference"}         = sub { 'net-ref' };
	*{"${pkg}::subnet_reference"}          = sub { 'subnet-ref' };
	*{"${pkg}::get_network_security_groups"} = sub { ['default'] };
	*{"${pkg}::TRUE"}          = sub { 1 };
	*{"${pkg}::for_scale"}     = sub { $_[2] };
	*{"${pkg}::iaas"}          = sub { $iaas };
	*{"${pkg}::vm_type_definition"}   = sub { +{ name => $_[1] } };
	*{"${pkg}::disk_type_definition"} = sub { +{ name => $_[1] } };
	*{"${pkg}::network_definition"}   = sub {
		my ($s, $name, %args) = @_;
		push @network_calls, { name => $name, %args };
		# Genesis reads with while (<$fh>), which assigns to $_.  If the caller
		# has $_ aliased to a constant, that dies as a read-only modification.
		open my $iter, '<', \"line\n" or die $!;
		while (<$iter>) { }
		return +{ name => $name, subnets => [{ az => 'env-z2' }] };
	};
	*{"${pkg}::build_cloud_config"}   = sub { $built = $_[1]; $built };
	*{"${pkg}::env"}          = sub {
		bless {}, 'Stub::Env';
	};
	*{"Stub::Env::iaas"}  = sub { 'pve' };
	*{"Stub::Env::name"}  = sub { 'test-env' };
	*{"Stub::Env::lookup"} = sub {
		my ($s, $key, $default) = @_;
		return exists $lookups{$key} ? $lookups{$key} : $default;
	};
	*{"Stub::Env::ocfp_config_lookup"} = sub { $_[2] };
}

sub run_hook {
	my (%f) = @_;
	%features = %f; @network_calls = (); $built = undef;
	my $self = bless {}, $pkg;
	$self->perform;
	return $built;
}

sub by_name { my ($list, $name) = @_; (grep { $_->{name} eq $name } @$list)[0] }

# Only valkey: the cloud config is what it was before the other forges.
{
	my $cc = run_hook(valkey => 1);
	is_deeply([map { $_->{name} } @{$cc->{networks}}], ['blacksmith', 'valkey-service'],
		'valkey alone generates only the valkey-service forge network');
	is_deeply([map { $_->{name} } @network_calls], ['blacksmith', 'valkey-service'],
		'network_definition is called for blacksmith and valkey-service only');
	my $call = $network_calls[1];
	is($call->{strategy}, 'ocfp', 'valkey-service uses the ocfp strategy');
	is($call->{name_prefix}, '', 'valkey-service has an empty name prefix');
	is_deeply($call->{dynamic_subnets}{subnets}, ['ocfp-1'], 'valkey-service reads subnet ocfp-1');
	is_deeply($call->{dynamic_subnets}{allocation}, { size => 0, statics => 0 }, 'valkey-service allocates nothing dynamically');
	is($cc->{networks}[1]{subnets}[0]{az}, 'z1', 'valkey-service subnet az is the bare z1');
	is_deeply([map { $_->{name} } @{$cc->{azs}}], ['z1'], 'the bare z1 az is defined');
}

# No forge features at all: no forge networks, no z1.
{
	my $cc = run_hook();
	is_deeply([map { $_->{name} } @{$cc->{networks}}], ['blacksmith'], 'no forge feature, no forge network');
	is_deeply($cc->{azs}, [], 'no forge feature, no z1 az');
}

# Redis and RabbitMQ get the same network as valkey.
{
	my $cc = run_hook(valkey => 1, redis => 1, rabbitmq => 1);
	is_deeply([map { $_->{name} } @{$cc->{networks}}],
		['blacksmith', 'valkey-service', 'redis-service', 'rabbitmq-service'],
		'each enabled forge generates its own service network');
	my ($valkey, $redis, $rabbit) = @network_calls[1 .. 3];
	for my $c ($redis, $rabbit) {
		is($c->{strategy}, 'ocfp', "$c->{name} uses the ocfp strategy");
		is($c->{name_prefix}, '', "$c->{name} has an empty name prefix");
		is_deeply($c->{dynamic_subnets}{subnets}, ['ocfp-1'], "$c->{name} reads subnet ocfp-1");
		is_deeply($c->{dynamic_subnets}{allocation}, { size => 0, statics => 0 }, "$c->{name} allocates nothing dynamically");
		is_deeply($c->{dynamic_subnets}{cloud_properties_for_iaas}, $valkey->{dynamic_subnets}{cloud_properties_for_iaas},
			"$c->{name} carries the same cloud properties as valkey-service");
		is(by_name($cc->{networks}, $c->{name})->{subnets}[0]{az}, 'z1', "$c->{name} subnet az is the bare z1");
	}
}

# Redis alone and RabbitMQ alone.
{
	my $cc = run_hook(redis => 1);
	is_deeply([map { $_->{name} } @{$cc->{networks}}], ['blacksmith', 'redis-service'], 'redis alone');
	is_deeply([map { $_->{name} } @{$cc->{azs}}], ['z1'], 'redis alone defines the z1 az its network uses');
	$cc = run_hook(rabbitmq => 1);
	is_deeply([map { $_->{name} } @{$cc->{networks}}], ['blacksmith', 'rabbitmq-service'], 'rabbitmq alone');
	is_deeply([map { $_->{name} } @{$cc->{azs}}], ['z1'], 'rabbitmq alone defines the z1 az its network uses');
}

# The pxc forge's plans default to the pxc-service network.
{
	my $cc = run_hook(pxc => 1);
	is_deeply([map { $_->{name} } @{$cc->{networks}}], ['blacksmith', 'pxc-service'], 'pxc alone');
	is_deeply([map { $_->{name} } @{$cc->{azs}}], ['z1'], 'pxc alone defines the z1 az its network uses');
	my $c = $network_calls[1];
	is($c->{name_prefix}, '', 'pxc-service has an empty name prefix');
	is_deeply($c->{dynamic_subnets}{subnets}, ['ocfp-1'], 'pxc-service reads subnet ocfp-1');
}

# The patroni forge's plans default to the patroni-service network.
{
	my $cc = run_hook(patroni => 1);
	is_deeply([map { $_->{name} } @{$cc->{networks}}], ['blacksmith', 'patroni-service'], 'patroni alone');
	my $c = $network_calls[1];
	is($c->{name_prefix}, '', 'patroni-service has an empty name prefix');
}

# PostgreSQL gets the same network, and only when its feature is on.
{
	my $cc = run_hook(postgresql => 1);
	is_deeply([map { $_->{name} } @{$cc->{networks}}], ['blacksmith', 'postgresql-service'], 'postgresql alone');
	is_deeply([map { $_->{name} } @{$cc->{azs}}], ['z1'], 'postgresql alone defines the z1 az its network uses');
	my $c = $network_calls[1];
	is($c->{strategy}, 'ocfp', 'postgresql-service uses the ocfp strategy');
	is($c->{name_prefix}, '', 'postgresql-service has an empty name prefix');
	is_deeply($c->{dynamic_subnets}{subnets}, ['ocfp-1'], 'postgresql-service reads subnet ocfp-1');
	is($cc->{networks}[1]{subnets}[0]{az}, 'z1', 'postgresql-service subnet az is the bare z1');

	$cc = run_hook(valkey => 1, redis => 1);
	ok(!by_name($cc->{networks}, 'postgresql-service'), 'no postgresql feature, no postgresql-service network');
	$cc = run_hook(mariadb => 1);
	ok(!by_name($cc->{networks}, 'postgresql-service'), 'another forge alone does not add postgresql-service');
}

# MariaDB and Kubernetes get the same network, and only when their feature is on.
for my $forge (qw(mariadb kubernetes)) {
	my $cc = run_hook($forge => 1);
	is_deeply([map { $_->{name} } @{$cc->{networks}}], ['blacksmith', "$forge-service"], "$forge alone");
	is_deeply([map { $_->{name} } @{$cc->{azs}}], ['z1'], "$forge alone defines the z1 az its network uses");
	my $c = $network_calls[1];
	is($c->{name_prefix}, '', "$forge-service has an empty name prefix");
	is($cc->{networks}[1]{subnets}[0]{az}, 'z1', "$forge-service subnet az is the bare z1");

	$cc = run_hook(valkey => 1, redis => 1);
	ok(!by_name($cc->{networks}, "$forge-service"), "no $forge feature, no $forge-service network");
}

# The small vm_type sits beside default, with PVE defaults and overrides.
{
	%lookups = ();
	my $cc = run_hook(valkey => 1);
	my $small = by_name($cc->{vm_types}, 'small');
	ok($small, 'the small vm_type is present') or BAIL_OUT('no small vm_type');
	is($small->{cloud_properties}{cpu},  1,    'small defaults to 1 cpu');
	is($small->{cloud_properties}{ram},  1024, 'small defaults to 1024 MB of ram');
	is($small->{cloud_properties}{disk}, 8192, 'small defaults to 8192 MB of disk');
	is($small->{cloud_properties}{network_bridge}, 'vmbr0', 'small uses the PVE network bridge');

	my $default = by_name($cc->{vm_types}, 'default');
	is($default->{cloud_properties}{cpu},  1,     'default is unchanged: 1 cpu');
	is($default->{cloud_properties}{ram},  2048,  'default is unchanged: 2048 MB of ram');
	is($default->{cloud_properties}{disk}, 16384, 'default is unchanged: 16384 MB of disk');

	%lookups = (
		'bosh-configs.cpi.pve_service_small_cpu'  => 2,
		'bosh-configs.cpi.pve_service_small_ram'  => 1536,
		'bosh-configs.cpi.pve_service_small_disk' => 10240,
	);
	$small = by_name(run_hook(valkey => 1)->{vm_types}, 'small');
	is_deeply([@{$small->{cloud_properties}}{qw(cpu ram disk)}], [2, 1536, 10240],
		'small reads its size from the pve_service_small_* settings');
	$default = by_name($built->{vm_types}, 'default');
	is($default->{cloud_properties}{ram}, 2048, 'the small settings do not move default');
	%lookups = ();
}

# The small vm_type carries cloud properties on every CPI, through the real
# Genesis selector.
for my $cpi (qw(openstack aws azure google vsphere stackit pve)) {
	$iaas = $cpi;
	my $small = by_name(run_hook(valkey => 1)->{vm_types}, 'small');
	ok($small && ref $small->{cloud_properties} eq 'HASH' && %{$small->{cloud_properties}},
		"small has cloud properties on $cpi");
}
$iaas = 'pve';

# Forge plans that name no disk type ask for a bare default one (the
# postgresql cluster plan does), so a raw default disk_type must sit beside
# the default vm_type whenever a forge feature is on, sized like blacksmith.
for my $forge (qw(valkey redis rabbitmq postgresql mariadb kubernetes)) {
	$iaas = 'pve';
	my $cc = run_hook($forge => 1);
	my $disk = by_name($cc->{disk_types}, 'default');
	ok($disk, "$forge: the bare default disk_type is present") or next;
	is($disk->{disk_size}, 16384, "$forge: default disk_type is 16384 MB on dev scale");
	is($disk->{cloud_properties}{storage}, 'local-lvm', "$forge: default disk_type uses the PVE disk storage");
}
for my $cpi (qw(openstack aws azure google vsphere stackit pve)) {
	$iaas = $cpi;
	my $disk = by_name(run_hook(valkey => 1)->{disk_types}, 'default');
	ok($disk && ref $disk->{cloud_properties} eq 'HASH', "default disk_type carries cloud properties on $cpi");
}
$iaas = 'pve';
{
	my $cc = run_hook(postgresql => 1);
	my $bs = by_name($cc->{disk_types}, 'blacksmith');
	my $def = by_name($cc->{disk_types}, 'default');
	is(scalar(grep { $_->{name} eq 'default' } @{$cc->{disk_types}}), 1, 'default disk_type appears once');
	ok($bs, 'the blacksmith disk_type is still present');
}

done_testing;
