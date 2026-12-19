#!/usr/bin/env perl
# The kit-generated valkey-service, postgresql-service, and kubernetes-service
# networks only define the bare z1 az, so the default cluster plan of each
# forge must be pinned to [z1]. The forge's own plan template defaults to
# [z1, z2] (or [z1, z2, z3] for kubernetes), which the broker cannot place on
# those networks.
#
# Needs spruce (or graft installed under that name) on PATH.

use v5.20;
use warnings;
use FindBin;
use File::Temp qw(tempdir);
use JSON::PP;
use Test::More;

my $kit = "$FindBin::Bin/..";
my $dir = tempdir(CLEANUP => 1);

my %job = (
	valkey     => 'valkey-blacksmith-plans',
	postgresql => 'postgresql-blacksmith-plans',
	kubernetes => 'kubernetes-blacksmith-plans',
);

for my $forge (qw(valkey postgresql kubernetes)) {
	my $envfile = "$dir/$forge.yml";
	open my $fh, '>', $envfile or die "$envfile: $!";
	print $fh "genesis: {env: test, bosh_env: test}\nparams: {}\n";
	close $fh;
	my $files = "$kit/manifests/forges/$forge.yml $envfile";
	my $json = qx(spruce merge $files 2>/dev/null | spruce json);
	is($? >> 8, 0, "$forge manifest merges");
	my $doc = decode_json($json);
	my ($j) = grep { $_->{name} eq $job{$forge} } @{$doc->{instance_groups}[0]{jobs}};
	my $plans = $j->{properties}{plans};
	is_deeply($plans->{cluster}{azs}, ['z1'], "$forge: the default cluster plan azs are exactly [z1]");
}

done_testing;
