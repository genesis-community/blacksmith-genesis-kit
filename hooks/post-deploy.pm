package Genesis::Hook::PostDeploy::Blacksmith v1.6.4;

use v5.20; # Genesis min perl version is 5.20
use warnings;

# Only needed for development
BEGIN {push @INC, $ENV{GENESIS_LIB} ? $ENV{GENESIS_LIB} : $ENV{HOME}.'/.genesis/lib'}

use parent qw(Genesis::Hook::PostDeploy);

use Genesis qw/info warning error bail run/;
use File::Basename qw/dirname/;

# Include common utilities
do(dirname(__FILE__) . '/_util.pm');

# The blueprint decides how CredHub cleanup is wired, and the check below
# follows that same decision through credhub_cleanup_state.
require(dirname(__FILE__) . '/blueprint.pm');

# init - Initialize the hook and check minimum Genesis version {{{
sub init {
  my ($class, %ops) = @_;
  my $obj = $class->SUPER::init(%ops);
  $obj->check_minimum_genesis_version('3.1.0-rc.20');
  return $obj;
}

# }}}

# perform - Execute post-deployment tasks for Blacksmith environments {{{
sub perform {
  my ($self) = @_;
  my $env = $self->env;

  if ($self->deploy_successful) {
    info("\n#G{✓} #M{%s} Blacksmith Service Broker deployed successfully!\n", $env->name);

    # Seed the blacksmith_services_ca into this deployment's config server
    # so forge service instances can resolve it without requiring the
    # operator to have run the "register" addon first.
    $self->sync_blacksmith_services_ca();

    # Warn, without ever failing the deploy, when the UAA client that the
    # credhub-cleanup feature depends on can't get a token.
    $self->check_credhub_cleanup_client();

    # Provide helpful post-deployment information
    $self->display_deployment_summary();

    # Run post-deployment validations
#    $self->validate_deployment();

    # Display next steps
    $self->display_next_steps();
  } else {
    error("\n#R{Error} Blacksmith deployment failed.\n");
    error("\nPlease check the deployment logs for errors.\n");
    error("Common issues to check:\n");
    error("  - Cloud config requirements\n");
    error("  - Network connectivity\n");
    error("  - IaaS credentials\n");
    error("  - Resource availability\n");
  }

  return $self->done();
}

# }}}

# sync_blacksmith_services_ca - Seed blacksmith_services_ca into credhub {{{
sub sync_blacksmith_services_ca {
  my ($self) = @_;

  return 1 unless $self->_needs_blacksmith_ca_sync();

  info("\n#Bu{Certificate Synchronization}\n\n");

  unless ($self->_sync_blacksmith_services_ca()) {
    # Without the CA, every service instance provisioning fails with a
    # credhub 404, so a failed sync must fail the deploy.
    bail(
      "The BOSH deployment itself succeeded, but the final step of the\n".
      "deploy failed.  Synchronizing blacksmith_services_ca into credhub\n".
      "did not complete:\n%s\n\n".
      "You do not need to redeploy.  Service instance provisioning will\n".
      "fail with a credhub 404 for blacksmith_services_ca until the\n".
      "synchronization is repeated.  Once the cause is fixed, run\n".
      "'#G{%s do register}', which needs no arguments.  It also\n".
      "re-registers or updates the service broker in Cloud Foundry, and it\n".
      "is safe to repeat.",
      $self->{blacksmith_ca_sync_error} // 'no error was reported',
      scalar($self->env->get_call_path_with_env())
    );
  }

  return 1;
}

# }}}

# check_credhub_cleanup_client - Confirm the blacksmith_credhub UAA client can authenticate {{{
#
# Runs when the blueprint wired CredHub cleanup, or would have wired it had
# the director's exodus record been complete. That is an external director
# without the skip-credhub-cleanup feature, and the decision comes from the
# blueprint's credhub_cleanup_state so the two never disagree. When the
# record lacks a key the blueprint warned about at deploy time, this repeats
# that warning and requests no token.
#
# Requests a client-credentials token from the director's UAA, which is the
# director address from the bosh exodus record on port 8443, trusted through
# the exodus ca_cert. The client ID and secret come from the same record, and
# reach curl through "-K -" on standard input, so the secret never appears in
# a process's arguments, and the response body goes to /dev/null so no token
# is printed. This check only warns, because a deploy that already succeeded
# shouldn't be reported as failed over an optional cleanup feature.
sub check_credhub_cleanup_client {
  my ($self) = @_;

  my $state = Genesis::Hook::Blueprint::Blacksmith::credhub_cleanup_state($self);
  return 1 unless $state->{warning} || ($state->{file} // '') eq 'manifests/addons/credhub-cleanup.yml';

  my $env = $self->env;

  info("\n#Bu{CredHub Cleanup Client}\n\n");

  if ($state->{warning}) {
    warning("%s\n", $state->{warning});
    return 0;
  }

  my $bosh_slug = $env->name.'/bosh';
  my $client_id = $env->lookup('params.credhub_cleanup.client_id');
  $client_id = $env->exodus_lookup('blacksmith_credhub_client_id', undef, $bosh_slug)
    unless defined($client_id) && $client_id =~ /\S/;
  my $secret = $env->exodus_lookup('blacksmith_credhub_client_secret', undef, $bosh_slug);
  my $url = $env->exodus_lookup('url', undef, $bosh_slug);
  my $ca  = $env->exodus_lookup('ca_cert', undef, $bosh_slug);

  my ($host) = defined($url) ? $url =~ m{^https://([^/:]+)} : ();
  unless (defined($host) && defined($ca) && $ca =~ /\S/) {
    warning("#Y{Warning:} Could not check the %s UAA client, because the bosh exodus record %s%s lacks a usable url or ca_cert.\n",
      $client_id, $env->exodus_mount, $bosh_slug);
    return 0;
  }
  my $uaa = "https://$host:8443/oauth/token";

  require File::Temp;
  my $ca_file = File::Temp->new(SUFFIX => '.pem');
  print {$ca_file} $ca;
  close($ca_file);

  (my $safe_id = $client_id) =~ s/[^A-Za-z0-9_.\-]//g;
  (my $safe_secret = $secret) =~ s/(["\\])/\\$1/g;
  my $curl_cfg = sprintf(qq{user = "%s:%s"\n}, $safe_id, $safe_secret);

  my ($status, $rc) = run(
    {stdin => $curl_cfg, stderr => 0},
    'curl -s -o /dev/null -w "%{http_code}" --connect-timeout 10 --max-time 20 '.
    '--cacert "$1" -K - -d grant_type=client_credentials "$2"',
    $ca_file->filename, $uaa
  );
  $status //= '';
  $status =~ s/\s+//g;

  if ($rc == 0 && $status eq '200') {
    info("  #G{✓} CredHub cleanup client %s can authenticate\n", $client_id);
    return 1;
  }

  warning("#Y{Warning:} CredHub cleanup client %s could not get a token from %s (status %s).\n", $client_id, $uaa, ($status || "none, curl exit $rc"));
  warning("  Likely cause: the client is missing from the director's UAA, or the director's exodus record holds a secret that does not match the client.\n");
  warning("  Repair: redeploy the director with the current BOSH kit release, which creates the client and publishes its secret.\n");
  warning("  The deploy itself succeeded, and service instances are not cleaned up from CredHub until this is fixed.\n");
  return 0;
}

# }}}

# display_deployment_summary - Display deployment summary information {{{
sub display_deployment_summary {
  my ($self) = @_;
  my $env = $self->env;
  my $cmd_with_env = $env->get_call_path_with_env();

  info("\n#Bu{Deployment Summary}\n\n");

  # Basic deployment info
  info("Environment:  #C{%s}\n", $env->name);
  info("Kit:          #C{%s v%s}\n", $ENV{GENESIS_KIT_NAME}, $ENV{GENESIS_KIT_VERSION});

  # IaaS information
  my $iaas = $self->_determine_iaas();
  info("IaaS:         #C{%s}\n", $iaas);

  # Enabled forges
  my @forges;
  push @forges, 'Redis' if $self->want_feature('redis');
  push @forges, 'Valkey' if $self->want_feature('valkey');
  push @forges, 'PostgreSQL' if $self->want_feature('postgresql');
  push @forges, 'RabbitMQ' if $self->want_feature('rabbitmq');
  push @forges, 'MariaDB' if $self->want_feature('mariadb');
  push @forges, 'PXC (MySQL)' if $self->want_feature('pxc');
  push @forges, 'Patroni (PostgreSQL)' if $self->want_feature('patroni');

  if (@forges) {
    info("\nEnabled Service Forges:\n");
    for my $forge (@forges) {
      info("   #M{%s}\n", $forge);
    }
  } else {
    warning("\n#Y{Warning:} No service forges are enabled.\n");
  }

  # Security features
  info("\nSecurity Features:\n");
  info("   Broker TLS:  %s\n",
    $self->want_feature('broker-tls') ? '#G{Enabled}' : '#Y{Disabled}');
  info("   Redis TLS:   %s\n",
    $self->want_feature('redis-tls') ? '#G{Enabled}' : '#Y{Disabled}')
    if $self->want_feature('redis');
  info("   RabbitMQ TLS: %s\n",
    $self->want_feature('rabbitmq-tls') ? '#G{Enabled}' : '#Y{Disabled}')
    if $self->want_feature('rabbitmq');

  # Backup configuration
  if ($self->want_feature('shield-backups')) {
    info("\nBackup Configuration:\n");
    info("   Shield Backups: #G{Enabled}\n");
  }
}

# }}}

# validate_deployment - Run post-deployment validations {{{
sub validate_deployment {
  my ($self) = @_;
  my $env = $self->env;

  info("\n#Bu{Post-deployment Validation}\n\n");

  # Check Blacksmith API connectivity
  my $ip = $self->_get_blacksmith_ip();
  my $port = $self->want_feature('broker-tls')
    ? $env->lookup('params.blacksmith_tls_port', 443)
    : $env->lookup('params.blacksmith_port', 3000);
  my $scheme = $self->want_feature('broker-tls') ? 'https' : 'http';
  my $url = "$scheme://$ip:$port";

  info("Checking Blacksmith API availability (%s/v2/catalog)...\n", $url);
  my ($curl_out, $curl_rc) = run(
    {stderr => 0},
    'curl -k -s -o /dev/null -w "%{http_code}" --connect-timeout 5 "$%s/v2/catalog"',
    $url
  );

  if ($curl_rc == 0 && $curl_out =~ /^[23]\d\d$/) {
    info("  ✓ API endpoint is responding (HTTP %s)\n", $curl_out);
  } else {
    warning("  ✗ API endpoint is not responding\n");
    warning("  The service may still be starting up.\n");
  }

  # Check internal BOSH director if applicable
  unless ($self->want_feature('external-bosh') || $self->want_feature('ocfp')) {
    info("\nChecking internal BOSH director...\n");
    my $bosh_ip = $env->exodus_lookup('bosh_address', undef);
    if ($bosh_ip) {
      info("  Internal BOSH director: #C{%s}\n", $bosh_ip);
    } else {
      warning("  Internal BOSH director information not found\n");
    }
  }
}

# }}}

# display_next_steps - Display helpful next steps {{{
sub display_next_steps {
  my ($self) = @_;
  my $env = $self->env;
  my $cmd_with_env = $env->get_call_path_with_env();

  info("\n#Bu{Next Steps}\n\n");

  info("1. View deployment details:\n");
  info("   #G{%s info}\n\n", $cmd_with_env);

  info("2. Access the Blacksmith Web UI:\n");
  info("   #G{%s do open}\n\n", $cmd_with_env);

  info("3. Register with Cloud Foundry (if applicable):\n");
  info("   #G{%s do register <cf-deployment>}\n\n", $cmd_with_env);

  info("4. View the service catalog:\n");
  info("   #G{%s do boss catalog}\n\n", $cmd_with_env);

  if ($self->want_feature('shield-backups')) {
    info("5. Configure Shield backup schedules:\n");
    info("   Access Shield UI and configure backup policies\n\n");
  }

  info("For troubleshooting service provisioning issues:\n");
  info("  - Check BOSH tasks: #G{%s do curl /b/tasks}\n", $cmd_with_env);
  info("  - View BOSH VMs: #G{%s do curl /b/blacksmith/vms}\n", $cmd_with_env);
  info("  - Check logs: #G{%s do boss logs}\n\n", $cmd_with_env);
}

# }}}

# _determine_iaas - Helper to determine which IaaS is being used {{{
sub _determine_iaas {
  my ($self) = @_;

  for my $iaas (qw(aws azure google openstack vsphere)) {
    return uc($iaas) if $self->want_feature($iaas);
  }

  return 'External BOSH' if $self->want_feature('external-bosh');
  return 'OCFP' if $self->want_feature('ocfp');
  return 'Unknown';
}

# }}}

1;
# vim: set ts=2 sw=2 sts=2 noet fdm=marker foldlevel=1:
