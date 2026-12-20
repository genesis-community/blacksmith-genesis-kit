package Genesis::Hook::CloudConfig::Blacksmith v1.6.5;

use v5.20;
use warnings; # Genesis min perl version is 5.20

# Only needed for development
BEGIN {push @INC, $ENV{GENESIS_LIB} ? $ENV{GENESIS_LIB} : $ENV{HOME}.'/.genesis/lib'}

use parent qw(Genesis::Hook::CloudConfig);

use Genesis::Hook::CloudConfig::Helpers qw/gigabytes megabytes/;

use Genesis qw/bail/;
use JSON::PP;

sub init {
  my $class = shift;
  my $obj = $class->SUPER::init(@_);
  # 3.2.0 carries az_cloud_properties, which the forge zone below relies on.
  $obj->check_minimum_genesis_version('3.2.0');
  return $obj;
}

sub perform {
  my ($self) = @_;
  return 1 if $self->completed;

  my $iaas = $self->env->iaas;
  my $config = $self->build_cloud_config({
      'azs' => [
        # The valkey, redis, rabbitmq, postgresql, mariadb, and kubernetes forge release job
        # plans hardcode a bare "z1" az default (`meta.azs || [z1]`). Live directors only define
        # env-namespaced azs (eg <env>-z1/-z2/-z3) via the director's own
        # config, never a plain "z1" - so the default plan can't resolve
        # without this. Provided as a raw entry, bypassing az naming
        # helpers, mirroring the vm_type "default" raw-hashref approach
        # below. If a future base/named config also defines a plain "z1",
        # BOSH's cloud-config merge applies to whichever named configs are
        # attached to the deployment - this entry is not deduplicated
        # against other named configs, so watch for a collision there.
        #
        # The zone mirrors the cloud properties of one of the director's own
        # zones (params.forge_az, default z1) rather than carrying none. On
        # Proxmox that is the target_node pin the ocfp CLI wrote into the
        # zone record, so forge VMs land on that zone's host instead of
        # wherever the CPI's placement scorer picks; on vSphere it is the
        # datacenter and cluster. Any IaaS whose zones carry no cloud
        # properties still gets an empty hash, as before.
        ($self->_forge_features ?
          ({
            name => 'z1',
            ($self->cpi_enabled ? (cpi => $self->cpi_name) : ()),
            cloud_properties => $self->az_cloud_properties($self->_forge_az),
          }) : ()
        ),
      ],
			'networks' => [
				$self->network_definition('blacksmith',
					strategy => 'ocfp',
					dynamic_subnets => {
						subnets => ['ocfp-1'],
						allocation => {
							size => 0,
              statics => 0,
            },
            cloud_properties_for_iaas => {
              openstack => {
                'net_id' => $self->network_reference('id'),
                'security_groups' => ['default']
              },
              aws => {
                'subnet' => $self->subnet_reference('id'),
                'security_groups' => $self->get_network_security_groups(),
              },
              azure => {
                'security_group' => scalar $self->env->lookup('azure_default_sg', 'default'),
              },
              google => {},
              vsphere => {},
              stackit => {
                'net_id' => $self->network_reference('id'),
                'security_groups' => scalar $self->env->lookup('stackit_default_security_groups', ['default'])
              },
              pve => {
                'bridge' => $self->_pve_cpi_setting('pve_network_bridge', 'network_bridge', 'vmbr0'),
              }
            }
					}
        ),
        # The valkey, redis, rabbitmq, postgresql, mariadb, kubernetes, pxc, and
        # patroni forge releases hardcode a bare
        # <forge>-service network name as the default in their plan templates
        # (eg `meta.net || "valkey-service"`), so each must exist unprefixed
        # for the default plans to resolve without a manually uploaded
        # supplemental cloud config.  See _forge_service_network.
        $self->_forge_service_networks,
      ],
      'vm_types' => [
        # The valkey/redis/rabbitmq/postgresql/mariadb/kubernetes forge releases all hardcode
        # this bare vm_type name as their default plan's sizing (see each
        # forge's *-blacksmith-plans job templates). Provided as a raw
        # cloud-config entry (bypassing vm_type_definition's automatic
        # env-namespaced naming) so the default plan resolves without an
        # operator having to hand-upload a supplemental cloud config.
        {
          name => 'default',
          cloud_properties => scalar($self->_cloud_properties_for_iaas(
            openstack => {
              'instance_type' => $self->for_scale({ dev => 'g1a.2d', prod => 'g1a.4d' }, 'g1a.2d'),
              'boot_from_volume' => $self->TRUE,
              'root_disk' => { 'size' => 16 },
            },
            aws => {
              'instance_type' => $self->for_scale({ dev => 't3.small', prod => 'c6i.large' }, 't3.small'),
              'ephemeral_disk' => {
                'size' => $self->for_scale({ dev => 4096, prod => 8192 }, 4096),
                'type' => 'gp3',
                'encrypted' => $self->TRUE,
              },
              'metadata_options' => { 'http_tokens' => 'required' },
            },
            stackit => {
              'instance_type' => 'g1a.2d',
              'boot_from_volume' => $self->TRUE,
              'root_disk' => { 'size' => 16 },
            },
            pve => {
              'cpu'            => scalar($self->env->lookup('bosh-configs.cpi.pve_service_default_cpu',  $self->for_scale({ dev => 1, prod => 2 }, 1))),
              'ram'            => scalar($self->env->lookup('bosh-configs.cpi.pve_service_default_ram',  $self->for_scale({ dev => 2048, prod => 4096 }, 2048))),
              'disk'           => scalar($self->env->lookup('bosh-configs.cpi.pve_service_default_disk', $self->for_scale({ dev => 16384, prod => 32768 }, 16384))),
              'network_bridge' => $self->_pve_cpi_setting('pve_network_bridge', 'network_bridge', 'vmbr0'),
            },
          )),
        },
        # A smaller forge size for small instances.  The default vm_type
        # above is left alone, because BOSH recreates the VMs of a running
        # instance when its vm_type changes.  Plans pick this one with
        # `vm_type: small`.
        {
          name => 'small',
          cloud_properties => scalar($self->_cloud_properties_for_iaas(
            openstack => {
              'instance_type' => 'g1a.1d',
              'boot_from_volume' => $self->TRUE,
              'root_disk' => { 'size' => 8 },
            },
            aws => {
              'instance_type' => 't3.micro',
              'ephemeral_disk' => {
                'size' => 2048,
                'type' => 'gp3',
                'encrypted' => $self->TRUE,
              },
              'metadata_options' => { 'http_tokens' => 'required' },
            },
            azure => {
              'instance_type' => 'Standard_B1s',
            },
            google => {
              'machine_type' => 'e2-micro',
              'root_disk_size_gb' => 8,
              'root_disk_type' => 'pd-ssd',
            },
            vsphere => {
              'cpu' => 1,
              'ram' => 1024,
              'disk' => 8192,
            },
            stackit => {
              'instance_type' => 'g1a.1d',
              'boot_from_volume' => $self->TRUE,
              'root_disk' => { 'size' => 8 },
            },
            pve => {
              'cpu'            => scalar($self->env->lookup('bosh-configs.cpi.pve_service_small_cpu',  1)),
              'ram'            => scalar($self->env->lookup('bosh-configs.cpi.pve_service_small_ram',  1024)),
              'disk'           => scalar($self->env->lookup('bosh-configs.cpi.pve_service_small_disk', 8192)),
              'network_bridge' => $self->_pve_cpi_setting('pve_network_bridge', 'network_bridge', 'vmbr0'),
            },
          )),
        },
        $self->vm_type_definition('blacksmith',
          cloud_properties_for_iaas => {
            openstack => {
              'instance_type' => $self->for_scale({
                  dev => 'g1a.4d',
                  prod => 'g1a.8d'
                }, 'g1a.4d'),
              'boot_from_volume' => $self->TRUE,
              'root_disk' => {
                'size' => 32 # in gigabytes
              },
            },
            aws => {
              'instance_type' => $self->for_scale({
                  dev => 't3.medium',
                  prod => 'm6i.large'
                }, 't3.medium'),
              'ephemeral_disk' => {
                'size' => $self->for_scale({
                    dev => 8192,
                    prod => 16384
                  }, 4096),
                'type' => 'gp3',
                'encrypted' => $self->TRUE
              },
              'metadata_options' => {
                'http_tokens' => 'required'
              },
            },
            azure => {
              'instance_type' => $self->for_scale({
                  dev => 'Standard_D2s_v3',
                  prod => 'Standard_D4s_v3'
                }, 'Standard_D2s_v3'),
            },
            google => {
              'machine_type' => $self->for_scale({
                  dev => 'n1-standard-2',
                  prod => 'n1-standard-4'
                }, 'n1-standard-2'),
              'root_disk_size_gb' => 32,
              'root_disk_type' => 'pd-ssd',
            },
            vsphere => {
              'cpu' => $self->for_scale({
                  dev => 2,
                  prod => 4
                }, 2),
              'ram' => $self->for_scale({
                  dev => 4096,
                  prod => 8192
                }, 4096),
              'disk' => 32768,
            },
            stackit => {
              'instance_type' => $self->for_scale({
                  dev => 'g1a.4d',
                  prod => 'g1a.8d'
                }, 'g1a.4d'),
              'boot_from_volume' => $self->TRUE,
              'root_disk' => {
                'size' => 32
              },
            },
            pve => {
              'cpu'            => scalar($self->env->lookup('bosh-configs.cpi.pve_blacksmith_cpu',  $self->for_scale({ dev => 2, prod => 4 }, 2))),
              'ram'            => scalar($self->env->lookup('bosh-configs.cpi.pve_blacksmith_ram',  $self->for_scale({ dev => 4096, prod => 8192 }, 4096))),
              'disk'           => scalar($self->env->lookup('bosh-configs.cpi.pve_blacksmith_disk', $self->for_scale({ dev => 32768, prod => 65536 }, 32768))),
              'network_bridge' => $self->_pve_cpi_setting('pve_network_bridge', 'network_bridge', 'vmbr0'),
            },
          },
        ),
        # PostgreSQL VM Types
        $self->vm_type_definition('postgres-small',
          cloud_properties_for_iaas => {
            stackit => {
              'instance_type' => 'g1a.4d',
              'boot_from_volume' => $self->TRUE,
              'root_disk' => {
                'size' => 16
              },
            },
            pve => {
              'cpu'            => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_small_cpu',  $self->for_scale({ dev => 1, prod => 2 }, 1))),
              'ram'            => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_small_ram',  $self->for_scale({ dev => 2048, prod => 4096 }, 2048))),
              'disk'           => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_small_disk', $self->for_scale({ dev => 16384, prod => 32768 }, 16384))),
              'network_bridge' => $self->_pve_cpi_setting('pve_network_bridge', 'network_bridge', 'vmbr0'),
            },
            aws => {
              'instance_type' => $self->for_scale({
                  dev => 't3.small',
                  prod => 'c6i.large'
                }, 't3.small'),
              'ephemeral_disk' => {
                'size' => $self->for_scale({
                    dev => 4096,
                    prod => 8192
                  }, 4096),
                'type' => 'gp3',
                'encrypted' => $self->TRUE
              },
              'metadata_options' => {
                'http_tokens' => 'required'
              },
            },
          },
        ),
        $self->vm_type_definition('postgres-medium',
          cloud_properties_for_iaas => {
            stackit => {
              'instance_type' => 'g1a.4d',
              'boot_from_volume' => $self->TRUE,
              'root_disk' => {
                'size' => 32
              },
            },
            pve => {
              'cpu'            => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_medium_cpu',  $self->for_scale({ dev => 2, prod => 4 }, 2))),
              'ram'            => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_medium_ram',  $self->for_scale({ dev => 4096, prod => 8192 }, 4096))),
              'disk'           => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_medium_disk', $self->for_scale({ dev => 32768, prod => 65536 }, 32768))),
              'network_bridge' => $self->_pve_cpi_setting('pve_network_bridge', 'network_bridge', 'vmbr0'),
            },
            aws => {
              'instance_type' => $self->for_scale({
                  dev => 't3.medium',
                  prod => 'c6i.xlarge'
                }, 't3.medium'),
              'ephemeral_disk' => {
                'size' => $self->for_scale({
                    dev => 4096,
                    prod => 8192
                  }, 4096),
                'type' => 'gp3',
                'encrypted' => $self->TRUE
              },
              'metadata_options' => {
                'http_tokens' => 'required'
              },
            },
          },
        ),
        $self->vm_type_definition('postgres-large',
          cloud_properties_for_iaas => {
            stackit => {
              'instance_type' => 'g1a.8d',
              'boot_from_volume' => $self->TRUE,
              'root_disk' => {
                'size' => 64
              },
            },
            pve => {
              'cpu'            => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_large_cpu',  $self->for_scale({ dev => 2, prod => 8 }, 2))),
              'ram'            => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_large_ram',  $self->for_scale({ dev => 8192, prod => 16384 }, 8192))),
              'disk'           => scalar($self->env->lookup('bosh-configs.cpi.pve_postgres_large_disk', $self->for_scale({ dev => 65536, prod => 131072 }, 65536))),
              'network_bridge' => $self->_pve_cpi_setting('pve_network_bridge', 'network_bridge', 'vmbr0'),
            },
            aws => {
              'instance_type' => $self->for_scale({
                  dev => 't3.large',
                  prod => 'c6i.2xlarge'
                }, 't3.large'),
              'ephemeral_disk' => {
                'size' => $self->for_scale({
                    dev => 4096,
                    prod => 8192
                  }, 4096),
                'type' => 'gp3',
                'encrypted' => $self->TRUE
              },
              'metadata_options' => {
                'http_tokens' => 'required'
              },
            },
          },
        ),
      ],
      'disk_types' => [
        # The postgresql forge release asks for this bare disk_type name when
        # a plan sets no disk_type (`plan["disk_type"] || 'default'`), and its
        # cluster plan passes it on as persistent_disk_type. Provided as a raw
        # cloud-config entry, like the default vm_type above, so it bypasses
        # env-namespaced naming and resolves without a hand-uploaded
        # supplemental cloud config. Sized and typed like the blacksmith one.
        {
          name => 'default',
          disk_size => $self->for_scale({ dev => 16384, prod => 65536 }, 16384),
          cloud_properties => scalar($self->_cloud_properties_for_iaas(%{$self->_blacksmith_disk_iaas})),
        },
        $self->disk_type_definition('blacksmith',
          common => {
            disk_size => $self->for_scale({
                dev => 16384, # 16 GB in MB
                prod => 65536, # 64 GB in MB
              }, 16384),
          },
          cloud_properties_for_iaas => $self->_blacksmith_disk_iaas,
        ),
        # PostgreSQL Disk Types
        $self->disk_type_definition('postgres-small',
          common => {
            disk_size => $self->for_scale({
                dev => 8192, # 8 GB in MB
                prod => 32768, # 32 GB in MB
              }, 8192),
          },
          cloud_properties_for_iaas => {
            stackit => {
              'type' => 'storage_premium_perf2',
            },
            aws => {
              'type' => 'gp3',
              'encrypted' => $self->TRUE,
            },
            pve => {
              'storage'     => $self->_pve_cpi_setting('pve_disk_storage', 'disk_storage', 'local-lvm'),
              'disk_format' => scalar($self->env->lookup('bosh-configs.cpi.pve_disk_format', 'raw')),
            },
          },
        ),
        $self->disk_type_definition('postgres-medium',
          common => {
            disk_size => $self->for_scale({
                dev => 16384, # 16 GB in MB
                prod => 65536, # 64 GB in MB
              }, 16384),
          },
          cloud_properties_for_iaas => {
            stackit => {
              'type' => 'storage_premium_perf4',
            },
            aws => {
              'type' => 'gp3',
              'encrypted' => $self->TRUE,
            },
            pve => {
              'storage'     => $self->_pve_cpi_setting('pve_disk_storage', 'disk_storage', 'local-lvm'),
              'disk_format' => scalar($self->env->lookup('bosh-configs.cpi.pve_disk_format', 'raw')),
            },
          },
        ),
        $self->disk_type_definition('postgres-large',
          common => {
            disk_size => $self->for_scale({
                dev => 32768, # 32 GB in MB
                prod => 131072, # 128 GB in MB
              }, 32768),
          },
          cloud_properties_for_iaas => {
            aws => {
              'type' => 'gp3',
              'encrypted' => $self->TRUE,
            },
            stackit => {
              'type' => 'storage_premium_perf6',
            },
            pve => {
              'storage'     => $self->_pve_cpi_setting('pve_disk_storage', 'disk_storage', 'local-lvm'),
              'disk_format' => scalar($self->env->lookup('bosh-configs.cpi.pve_disk_format', 'raw')),
            },
          },
        ),
      ],
    }
	);

  $self->done($config);

	return 1;

}


# _blacksmith_disk_iaas - per-IaaS cloud properties of the blacksmith disk type {{{
# Shared by the blacksmith disk_type and the raw default one, so the two stay
# sized and typed alike.
sub _blacksmith_disk_iaas {
  my ($self) = @_;
  return {
    openstack => {
      'type' => 'storage_premium_perf6',
    },
    aws => {
      'type' => 'gp3',
      'encrypted' => $self->TRUE,
    },
    azure => {
      'storage_account_type' => 'Premium_LRS',
    },
    google => {
      'type' => 'pd-ssd',
    },
    vsphere => {},
    stackit => {},
    pve => {
      'storage'     => $self->_pve_cpi_setting('pve_disk_storage', 'disk_storage', 'local-lvm'),
      'disk_format' => scalar($self->env->lookup('bosh-configs.cpi.pve_disk_format', 'raw')),
    },
  };
}
# }}}


# _forge_features - the forge features that are on {{{
# Plain foreach with a lexical, never map or grep over a literal list: those
# alias $_ to read-only constants, and Genesis code that assigns to $_ (as
# network_definition does) would die with "Modification of a read-only value".
sub _forge_features {
	my ($self) = @_;
	my @on;
	foreach my $feature (qw(valkey redis rabbitmq postgresql mariadb kubernetes pxc patroni)) {
		push @on, $feature if $self->want_feature($feature);
	}
	return @on;
}

# }}}
# _forge_service_networks - one network for each forge feature that is on {{{
sub _forge_service_networks {
	my ($self) = @_;
	my @networks;
	foreach my $feature ($self->_forge_features) {
		push @networks, $self->_forge_service_network("$feature-service");
	}
	return @networks;
}

# }}}
# _forge_service_network - the unprefixed network a forge's default plans deploy to {{{
sub _forge_service_network {
	my ($self, $name) = @_;
	return map {
		my $net = $_;
		# The subnet inherits an env-namespaced az (eg <env>-z2) from
		# the ocfp subnet data, but the default plans deploy instance
		# groups into the bare "z1" az defined above - BOSH requires
		# the instance group az to match an az of its network's
		# subnets, so realign the generated subnets to "z1".
		$_->{az} = 'z1' for @{$net->{subnets} // []};
		$net;
	} $self->network_definition($name,
		strategy => 'ocfp',
		# name_prefix => '' opts out of the usual env-namespaced naming
		# that network_definition applies.
		name_prefix => '',
		dynamic_subnets => {
			subnets => ['ocfp-1'],
			allocation => {
				size => 0,
				statics => 0,
			},
			cloud_properties_for_iaas => {
				openstack => {
					'net_id' => $self->network_reference('id'),
					'security_groups' => ['default']
				},
				aws => {
					'subnet' => $self->subnet_reference('id'),
					'security_groups' => $self->get_network_security_groups(),
				},
				azure => {
					'security_group' => scalar $self->env->lookup('azure_default_sg', 'default'),
				},
				google => {},
				vsphere => {},
				stackit => {
					'net_id' => $self->network_reference('id'),
					'security_groups' => scalar $self->env->lookup('stackit_default_security_groups', ['default'])
				},
				pve => {
					'bridge' => $self->_pve_cpi_setting('pve_network_bridge', 'network_bridge', 'vmbr0'),
				}
			}
		}
	);
}

# }}}
# _forge_az - the director zone whose cloud properties the bare forge z1 zone mirrors {{{
sub _forge_az {
	my ($self) = @_;
	my $az = scalar($self->env->lookup('params.forge_az', 'z1'));
	bail(
		"#c{params.forge_az} in the %s environment file must name one of the ".
		"director's availability zones (for example z2, %s-z2, or the zone's ".
		"key in the OCFP configuration), got %s.",
		$self->env->name, $self->env->name, defined($az) ? "'$az'" : 'nothing'
	) unless defined($az) && !ref($az) && length($az);
	return $az;
}

# }}}
# _pve_cpi_setting - resolve a PVE CPI setting from the env file, then the OCFP vault config, then a default {{{
sub _pve_cpi_setting {
	my ($self, $env_key, $vault_key, $default) = @_;
	my $value = scalar($self->env->lookup("bosh-configs.cpi.$env_key", undef));
	$value //= scalar($self->env->ocfp_config_lookup("cpi.pve.$vault_key", undef));
	$value //= $default;
	bail(
		"No PVE %s configured for %s: set #c{bosh-configs.cpi.%s} in the ".
		"environment file, or run #g{ocfp vault populate} so the OCFP config ".
		"provides #c{cpi/pve:%s}.",
		$vault_key, $self->env->name, $env_key, $vault_key
	) unless defined($value) && length($value);
	return $value;
}

# }}}

1;
# vim: set ts=2 sw=2 sts=2 noet fdm=marker foldlevel=1:
