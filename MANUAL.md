# Blacksmith Genesis Kit Manual

The **Blacksmith Genesis Kit** deploys a Blacksmith On-Demand
Services Broker for Cloud Foundry. Blacksmith uses BOSH to deploy
new data services instances on behalf of end users.

## Table of Contents

1. [Base Parameters](#base-parameters)
2. [Sizing and Deployment Parameters](#sizing-and-deployment-parameters)
3. [Blacksmith Broker Parameters](#blacksmith-broker-parameters)
4. [HTTP(S) Proxy Parameters](#https-proxy-parameters)
5. [Features](#features)
   - [IaaS Providers](#iaas-providers)
   - [Service Forges](#service-forges)
   - [Additional Features](#additional-features)
6. [Ubuntu Resolute Stemcells](#ubuntu-resolute-stemcells)
7. [Cloud Configuration](#cloud-configuration)
8. [Available Addons](#available-addons)
9. [Examples](#examples)
10. [History](#history)

## Base Parameters

- `ip` - The static IP address to deploy the Blacksmith broker
  to. This must exist within the static range of the `network`.

- `fqdn` - (Optional) The FQDN DNS Name of the Load Balancer 
  fronting the Blacksmith broker.

- `shareable` - When registering the service broker, advertise the
  services as shareable or not.

## Sizing and Deployment Parameters

- `network` - The name of the `network` (per cloud-config) where
  the blacksmith broker will be deployed. Defaults to `blacksmith`.

- `stemcell_os` - The operating system we want to deploy the Blacksmith service broker itself on. This defaults to `ubuntu-noble`.

- `stemcell_version` - The version of the stemcell to deploy. This defaults to `latest`.

- `vm_type` - The name of the `vm_type` (per cloud-config) that
  will be used to deploy the blacksmith broker VM. Defaults to
  `blacksmith`.

- `disk_size` - How big of a data disk to provide the Blacksmith
  broker, for persistent storage. Defaults to `20480` (20G).

The defaults above apply when `ocfp` is off. With `ocfp`, the AWS, PVE, and StackIT overlays take the VM type, network, and disk type from the cloud-config names that the kit builds for the environment. Those overlays also remove the persistent disk from the broker VM, so `disk_size` has no effect there.

## Blacksmith Broker Parameters

- `blacksmith_debug` - Whether or not to enable Blacksmith
  debug logging. Defaults to `false`, but you can set it to
  `true` if you really like log output.

- `blacksmith_port` - The TCP port that Blacksmith will bind to. This defaults to `3000`, or to `80` when the `broker-tls` feature is on, and `ocfp` always turns that feature on.

- `blacksmith_tls_port` - The TCP port that Blacksmith will bind to for tls traffic
  This defaults to `443`.

- `blacksmith_tls_certificate` - The certificate blacksmith should present for
  https traffic on the webui and api.

- `blacksmith_tls_key` - The corresponding key for the above certificate.

- `blacksmith_env` - An identifying string that will be used to
  differentiate Blacksmith brokers in their management UIs.
  Defaults to empty, but you probably want to set this.

### Blacksmith (Internal) BOSH Director Parameters

- `cloud_config` - A YAML chunk that defines an entire BOSH v2
  cloud-config that Blacksmith will deploy to its internal BOSH
  director.

- `releases` - A list of releases that Blacksmith should upload
  to its internal BOSH director, for use by service deployments.
  Each entry must include `name`, `version`, `url` and `sha1`
  keys. Most of the time, the Forge manifests will set these
  themselves, but sometimes you need to do your own thing.

- `stemcells` - A list of stemcells that Blacksmith should
  upload to its internal BOSH director, for use by service
  deployments. You will almost always have to specify these,
  since Forge manifests will rarely be in a position to anticipate
  your IaaS choices.

### Rabbitmq Parameters

- `emitter_skip_ssl_validation` - When `rabbitmq-autoscale` feature
  is selected, assuming that your are using self signed certificates,
  you would like to set it to `true`.

- `cf_skip_ssl_validation` - When `rabbitmq-autoscale` feature
  is selected, assuming that your are using self signed certificates,
  you would like to set it to `true`. The same parameter tells the
  broker itself to skip TLS verification of the CF API when the
  `cf-integration` feature is active; prefer `cf_cacert` there.

## HTTP(S) Proxy Parameters

- `http_proxy` - (Optional) URL of an HTTP proxy to use for any
  outbound HTTP (non-TLS) communication.

- `https_proxy` - (Optional) URL of an HTTP proxy to use for any
  outbound HTTPS (TLS) communication.

- `no_proxy` - A list of IPs, FQDNs, partial domains, etc. to
  skip the proxy and connect to directly. This has no effect if
  the `http_proxy` and `https_proxy` are not set.

## Features

### IaaS Providers

Blacksmith supports multiple infrastructure providers. You must select exactly one of the following IaaS features:

#### vSphere

- `vsphere` - Deploy the on-demand services to a VMWare
  vSphere hypervisor cluster. You will need to provide all of the
  information Blacksmith needs to contact the vCenter API for VM
  orchestration purposes.

  Activating this feature also activates the following parameters:

  - `vsphere_ip` - The IP address of your vCenter (VCSA) server
    that manages the vSphere environment to deploy to.

  - `vsphere_ephemeral_datastores` - A YAML list of data store
    names where the Blacksmith BOSH director will store ephemeral
    (operating systems) disks.

  - `vsphere_persistent_datastores` - A YAML list of data store
    names where the Blacksmith BOSH director will store persistent
    (data) disks.

  - `vsphere_datacenter` - The name of the vSphere data center
    where Blacksmith will deploy things. The clusters listed in
    `vsphere_clusters` must exist within this data center.

  - `vsphere_clusters` - A YAML list of vSphere cluster names
    where Blacksmith will deploy service VMs.

#### STACKIT (OpenStack)

- `stackit` - Deploy the on-demand services to a STACKIT
  OpenStack-compatible cloud. You will need to provide all of the
  information Blacksmith needs to contact the STACKIT API for VM
  orchestration purposes.

  Activating this feature also activates the following parameters:

  - `stackit_auth_url` - The URL of the STACKIT authentication endpoint

  - `stackit_username` - The username to authenticate with STACKIT

  - `stackit_password` - The password to authenticate with STACKIT

  - `stackit_domain` - The STACKIT domain name

  - `stackit_project` - The STACKIT project name

  - `stackit_region` - The STACKIT region to deploy to

  - `stackit_ssh_key` - The SSH key name to use for VM authentication

  - `stackit_default_security_groups` - A YAML list of security group names
    to apply to all VMs by default

  Note: STACKIT has a 1:1 correspondence of networks to subnets rather than a 
  single overarching network. This should be considered when designing your 
  cloud-config for STACKIT deployments.

#### AWS

- `aws` - Deploy the on-demand services to Amazon Web Services.
  You will need to provide all of the information Blacksmith needs to
  contact the AWS API for VM orchestration purposes.

  Activating this feature also activates the following parameters:

  - `aws_region` - The AWS region where Blacksmith will deploy VMs

  - `aws_access_key` - AWS access key for API authentication

  - `aws_secret_key` - AWS secret key for API authentication

  - `aws_default_security_groups` - A YAML list of security group names
    to apply to all VMs by default

#### Azure

- `azure` - Deploy the on-demand services to Microsoft Azure.
  You will need to provide all of the information Blacksmith needs to
  contact the Azure API for VM orchestration purposes.

  Activating this feature also activates the following parameters:

  - `azure_environment` - The Azure environment (AzureCloud, AzureUSGovernment, etc.)

  - `azure_subscription_id` - Your Azure subscription ID

  - `azure_tenant_id` - Your Azure tenant ID

  - `azure_client_id` - Your Azure client ID for authentication

  - `azure_client_secret` - Your Azure client secret for authentication

  - `azure_resource_group_name` - The resource group where VMs will be deployed

  - `azure_default_security_group` - The default security group to apply to all VMs

#### Google Cloud

- `google` - Deploy the on-demand services to Google Cloud Platform.
  You will need to provide all of the information Blacksmith needs to
  contact the Google Cloud API for VM orchestration purposes.

  Activating this feature also activates the following parameters:

  - `google_project_id` - Your Google Cloud project ID

  - `google_json_key` - The JSON service account key for authentication

  - `google_default_zone` - The default zone for VM deployments

#### OpenStack

- `openstack` - Deploy the on-demand services to an OpenStack cloud.
  You will need to provide all of the information Blacksmith needs to
  contact the OpenStack API for VM orchestration purposes.

  Activating this feature also activates the following parameters:

  - `openstack_auth_url` - The URL of the OpenStack authentication endpoint

  - `openstack_username` - The username to authenticate with OpenStack

  - `openstack_password` - The password to authenticate with OpenStack

  - `openstack_domain` - The OpenStack domain

  - `openstack_project` - The OpenStack project/tenant

  - `openstack_region` - The OpenStack region for deployment

  - `openstack_default_security_groups` - A YAML list of security group names
    to apply to all VMs by default

#### External BOSH

- `external-bosh` (IaaS substitute) - Deploy the on-demand services to an
  existing bosh director. You will need to provide all of the information
  Blacksmith needs to contact bosh director for deployments orchestration
  purposes.

  Activating this feature also activates the following parameters:

  - `external_bosh.address` - The IP address of the external BOSH director to
    deploy to.

  - `external_bosh.cacert` - The CA certificate of the external BOSH director.

  - `external_bosh.username` - The username to authenticate with the external
    bosh director. This user must have permissions to manage its deployments,
    upload releases and stemcells.

  - `external_bosh.password` - The password for the above user to authenticate
    against the external bosh director.

### Service Forges

Blacksmith uses "forges" to deploy different types of services. You can activate one or more of the following forge features:

#### PostgreSQL

- `postgresql` (Blacksmith Forge) - Enables the Blacksmith Service
  Broker to deploy PostgreSQL database services.

  Activating this feature also activates the following parameters:

  - `postgresql_plans` - A YAML fragment that contains the set of
     Cloud Foundry PostgreSQL service plans to offer.

  - `postgresql_service_name` - The name of the service, to be
    shown in the services marketplace.

    Defaults to `postgresql`.

  - `postgresql_service_id` - A globally unique (internal)
    identifier for this service.

    Defaults to `postgresql`.

  - `postgresql_service_description` - A long-form description of
    the service, for use in both console and web-based UIs.

    Defaults to `A dedicated PostgreSQL instance, deployed
    on-demand.`

  - `postgresql_service_tags` - The list of tags to apply to all
    new instances of this service.

    Defaults to `blacksmith`, `postgresql`, and `dedicated`. If
    you specify this, and you want the defaults too, you have to
    provide them explicitly.

  - `postgresql_service_limit` - An upper limit on the number of
    service instances _total_ that can be provisioned, regardless
    of per-plan limits. `0` (the default) imposes no global
    limit.

  Example configuration:
  ```yaml
  postgresql_plans:
    standalone:
      type: standalone
      vm_type: small
      network: services
      disk: 8_192
      limit: 10
      
    small-cluster:
      type: cluster
      vm_type: medium
      network: services
      disk: 8_192
      limit: 3
  ```

#### RabbitMQ

- `rabbitmq` (Blacksmith Forge) - Enables the Blacksmith Service
  Broker to deploy RabbitMQ messaging clusters. A comprehensive 
  walkthrough can be found [here](rabbitmq-walkthrough.md)

  Activating this feature also activates the following parameters:

  - `rabbitmq_plans` - A YAML fragment that contains the set of
     Cloud Foundry RabbitMQ service plans to offer.

  - `rabbitmq_service_name` - The name of the service, to be
    shown in the services marketplace.

    Defaults to `rabbitmq`.

  - `rabbitmq_service_id` - A globally unique (internal)
    identifier for this service.

    Defaults to `rabbitmq`.

  - `rabbitmq_service_description` - A long-form description of
    the service, for use in both console and web-based UIs.

    Defaults to `A dedicated RabbitMQ instance, deployed
    on-demand.`

  - `rabbitmq_service_tags` - The list of tags to apply to all
    new instances of this service.

    Defaults to `blacksmith`, `rabbitmq`, and `dedicated`. If
    you specify this, and you want the defaults too, you have to
    provide them explicitly.

  - `rabbitmq_service_limit` - An upper limit on the number of
    service instances _total_ that can be provisioned, regardless
    of per-plan limits. `0` (the default) imposes no global
    limit.

  Example configuration:
  ```yaml
  rabbitmq_plans:
    single-node:
      type: standalone
      vm_type: small
      network: services
      disk: 8_192
      limit: 10
      
    three-node:
      type: cluster
      vm_type: medium
      network: services
      disk: 8_192
      limit: 5
  ```

  Additional RabbitMQ features:

  - `rabbitmq-tls` - Enables TLS communication to RabbitMQ while
    disabling non-TLS communication altogether.

  - `rabbitmq-dual-mode` - When enabled along with `rabbitmq-tls`, it also
    allows non-TLS communication.

  - `rabbitmq-dashboard-registration` - Adds a routable DNS record
    on CF for the service instances. It requires a CF deployment 
    already in place.

  - `rabbitmq-autoscale` - Enables autoscaling based on RabbitMQ's
    queue depth. It requires a CF deployment already in place
    along with the `app-autoscaler-integration` feature enabled.
    Autoscaling itself requires cf-app-autoscaler-genesis-kit.

#### Redis (deprecated)

> **Deprecated**: The Redis forge is deprecated. Use the
> [Valkey](#valkey) forge for all new service instances. Existing
> Redis instances remain supported; see the Redis-to-Valkey
> migration walkthroughs in `docs/walkthroughs/` for moving them.

- `redis` (Blacksmith Forge) - Enables the Blacksmith Service
  Broker to deploy Redis key-value instances that are either
  persistent (for durable key-value storage) or not (caches).

  Activating this feature also activates the following parameters:

  - `redis_plans` - A YAML fragment that contains the set of
     Cloud Foundry Redis service plans to offer.

  - `redis_service_name` - The name of the service, to be
    shown in the services marketplace.

    Defaults to `redis`.

  - `redis_service_id` - A globally unique (internal)
    identifier for this service.

    Defaults to `redis`.

  - `redis_service_description` - A long-form description of
    the service, for use in both console and web-based UIs.

    Defaults to `A dedicated Redis instance, deployed
    on-demand.`

  - `redis_service_tags` - The list of tags to apply to all
    new instances of this service.

    Defaults to `blacksmith`, `redis`, and `dedicated`. If
    you specify this, and you want the defaults too, you have to
    provide them explicitly.

  - `redis_service_limit` - An upper limit on the number of
    service instances _total_ that can be provisioned, regardless
    of per-plan limits. `0` (the default) imposes no global
    limit.

  Example configuration:
  ```yaml
  redis_plans:
    cache-small:
      type: cache
      vm_type: small
      network: services
      disk: 4_096
      limit: 10
      
    persistent-medium:
      type: persistent
      vm_type: medium
      network: services
      disk: 16_384
      limit: 5
  ```

  Additional Redis features:

  - `redis-tls` - Enables TLS encryption for Redis communications.

  - `redis-dual-mode` - When enabled along with `redis-tls`, allows both
    TLS and non-TLS communication.

#### Valkey

- `valkey` (Blacksmith Forge) - Enables the Blacksmith Service
  Broker to deploy Valkey key-value instances. Valkey is a Redis-compatible
  open-source key-value store supporting versions 7, 8, and 9.

  Activating this feature also activates the following parameters:

  - `valkey_plans` - A YAML fragment that contains the set of
     Cloud Foundry Valkey service plans to offer. Supports both
     standalone and cluster deployment types.

  - `valkey_service_name` - The name of the service, to be
    shown in the services marketplace.

    Defaults to `valkey`.

  - `valkey_service_id` - A globally unique (internal)
    identifier for this service.

    Defaults to `valkey`.

  - `valkey_service_description` - A long-form description of
    the service, for use in both console and web-based UIs.

    Defaults to `A dedicated Valkey instance, deployed
    on-demand.`

  - `valkey_service_tags` - The list of tags to apply to all
    new instances of this service.

    Defaults to `blacksmith`, `valkey`, `dedicated` and `redis`. If
    you specify this, and you want the defaults too, you have to
    provide them explicitly.

  - `valkey_service_limit` - An upper limit on the number of
    service instances _total_ that can be provisioned, regardless
    of per-plan limits. `0` (the default) imposes no global
    limit.

  Example configuration:
  ```yaml
  valkey_plans:
    standalone:
      name: standalone
      description: A dedicated Valkey server
      type: standalone
      version: 8
      vm_type: default
      limit: 10

    cluster:
      name: cluster
      description: A Valkey cluster with 3 masters and 3 replicas
      type: cluster
      version: 8
      vm_type: default
      limit: 5
  ```

  **Classic credential plans (opt-in)**

  The valkey forge also offers two classic plan types, `standalone-classic` and `cluster-classic`. They deploy the same Valkey as `standalone` and `cluster`, but every binding receives the shared password and no per-binding ACL user is created. Choose them for applications that can only authenticate with a password and cannot send a username.

  The kit doesn't offer the classic plans by default. The default `valkey_plans` holds only `standalone` and `cluster`, and setting `valkey_plans` replaces that list rather than adding to it. To offer the classic plans, we list them in `valkey_plans` and repeat any default plan we still want to offer. The plan's `type` selects the flavor, and the key we give the plan becomes its plan ID.

  ```yaml
  valkey_plans:
    standalone:
      name: standalone
      description: A dedicated Valkey server, with no redundancy or replication
      type: standalone
      version: 8
      vm_type: default
      limit: 7

    cluster:
      name: cluster
      description: A Valkey cluster with 3 master nodes and 3 replica nodes
      type: cluster
      version: 8
      vm_type: default
      limit: 5
      masters: 3
      replicas: 1
      azs: [z1]

    standalone-classic:
      name: standalone-classic
      description: A dedicated Valkey server with a shared password
      type: standalone-classic
      version: 8
      vm_type: default
      limit: 7

    cluster-classic:
      name: cluster-classic
      description: A Valkey cluster with a shared password
      type: cluster-classic
      version: 8
      vm_type: default
      limit: 5
      masters: 3
      replicas: 1
      azs: [z1]
  ```

  The cluster plans pin `azs` to `[z1]` because the network the kit provides for Valkey service instances defines only the `z1` zone. The classic plans take the same keys as the plans they mirror.

  Additional Valkey features:

  - `valkey-tls` - Enables TLS encryption for Valkey communications.

  - `valkey-dual-mode` - When enabled along with `valkey-tls`, allows both
    TLS and non-TLS communication.

#### PXC (MySQL)

- `pxc` (Blacksmith Forge) - Enables the Blacksmith Service
  Broker to deploy dedicated MySQL 8.4 instances on Percona XtraDB
  Cluster (pxc-release). A `standalone` plan runs one MySQL node; a
  `cluster` plan runs three Galera nodes behind two proxies. Service
  instances use `stemcell_os` and `stemcell_version`, so the
  `resolute` feature moves them to resolute too.

  Activating this feature also activates the following parameters:

  - `pxc_plans` - A YAML fragment that contains the set of
     Cloud Foundry MySQL service plans to offer. Each plan's `type`
     is `standalone` or `cluster`. The forge's README lists every
     plan key, including `disk`, `proxy_vm_type` and `tls_required`.

  - `pxc_service_name` - The name of the service, to be
    shown in the services marketplace.

    Defaults to `pxc`.

  - `pxc_service_id` - A globally unique (internal)
    identifier for this service.

    Defaults to `pxc`.

  - `pxc_service_description` - A long-form description of
    the service, for use in both console and web-based UIs.

    Defaults to `A dedicated MySQL 8.4 instance on Percona XtraDB
    Cluster, deployed on-demand`.

  - `pxc_service_tags` - The list of tags to apply to all
    new instances of this service.

    Defaults to `blacksmith`, `dedicated`, `mysql` and `pxc`. If
    you specify this, and you want the defaults too, you have to
    provide them explicitly.

  - `pxc_service_limit` - An upper limit on the number of
    service instances _total_ that can be provisioned, regardless
    of per-plan limits. `0` (the default) imposes no global
    limit.

  Example configuration:
  ```yaml
  pxc_plans:
    standalone:
      name: standalone
      description: A dedicated MySQL 8.4 server, with no replication
      type: standalone
      vm_type: default
      limit: 7

    cluster:
      name: cluster
      description: A 3-node MySQL 8.4 Galera cluster behind 2 proxies
      type: cluster
      vm_type: default
      limit: 5
  ```

  A binding returns the host, port, admin username and password, a
  `mysql://` URI and the Blacksmith services CA. MySQL serves TLS with
  a certificate that covers the binding's host names. The kit adds a
  `pxc-service` network to the cloud config, the plans' default
  network.

  The first service instance on a director compiles Percona XtraDB
  Cluster and XtraBackup from source, which can take more than an hour.
  Later instances reuse the compiled packages.

#### Patroni (PostgreSQL)

- `patroni` (Blacksmith Forge) - Enables the Blacksmith Service
  Broker to deploy dedicated PostgreSQL 18 instances managed by
  Patroni (patroni-forge). A `standalone` plan runs one PostgreSQL
  server; a `cluster` plan runs three nodes with synchronous
  replication and automatic failover, with HAProxy on each node
  forwarding to the leader. Service instances use `stemcell_os` and
  `stemcell_version`, so the `resolute` feature moves them to
  resolute too.

  Activating this feature also activates the following parameters:

  - `patroni_plans` - A YAML fragment that contains the set of
     Cloud Foundry PostgreSQL service plans to offer. Each plan's
     `type` is `standalone` or `cluster`, and its `users` is `admin`
     (the default) or `vulnscan`. The forge's README lists every
     plan key.

  - `patroni_backup_s3` - An S3-compatible bucket for backups and
    the WAL archive: `endpoint`, `bucket`, `key` and `secret`, and
    optionally `port`, `region`, `uri_style`, `verify_tls` and `ca`.
    Each instance keeps its own encrypted path in the bucket. Leave
    it unset to run instances without backups. Keep `key` and
    `secret` in vault rather than in the environment file.

  - `patroni_service_name` - The name of the service, to be
    shown in the services marketplace.

    Defaults to `patroni`.

  - `patroni_service_id` - A globally unique (internal)
    identifier for this service.

    Defaults to `patroni`.

  - `patroni_service_description` - A long-form description of
    the service, for use in both console and web-based UIs.

    Defaults to `A dedicated PostgreSQL 18 instance, managed by
    Patroni, deployed on-demand`.

  - `patroni_service_tags` - The list of tags to apply to all
    new instances of this service.

    Defaults to `blacksmith`, `dedicated`, `postgresql` and
    `patroni`. If you specify this, and you want the defaults too,
    you have to provide them explicitly.

  - `patroni_service_limit` - An upper limit on the number of
    service instances _total_ that can be provisioned, regardless
    of per-plan limits. `0` (the default) imposes no global
    limit.

  Example configuration:
  ```yaml
  patroni_plans:
    standalone:
      name: standalone
      description: A dedicated PostgreSQL 18 server, with no replication
      type: standalone
      vm_type: default
      limit: 7

    cluster:
      name: cluster
      description: A 3-node PostgreSQL 18 cluster with automatic failover
      type: cluster
      vm_type: default
      limit: 5

  patroni_backup_s3:
    endpoint: s3.example.com
    bucket:   pg-backups
    key:      AKEXAMPLE
    secret:   secret-example
  ```

  An `admin` plan's binding returns the host, port, database name,
  username and password, a `postgresql://` URI and the Blacksmith
  services CA; the `admin` role has `CREATEDB CREATEROLE` but is not
  a superuser. A `vulnscan` plan's binding returns vulnscan's five
  DSNs instead. PostgreSQL serves TLS with a certificate that covers
  the binding's host names, so `sslmode=verify-full` works. The kit
  adds a `patroni-service` network to the cloud config, the plans'
  default network.

#### MariaDB

- `mariadb` (Blacksmith Forge) - Enables the Blacksmith Service
  Broker to deploy MariaDB / MySQL database services.

  This forge is currently experimental, and only supports
  standalone, single-node service deployments.

  Activating this feature also activates the following parameters:

  - `mariadb_plans` - A YAML fragment that contains the set of
     Cloud Foundry MariaDB / MySQL service plans to offer.

  - `mariadb_service_name` - The name of the service, to be
    shown in the services marketplace.

    Defaults to `mariadb`.

  - `mariadb_service_id` - A globally unique (internal)
    identifier for this service.

    Defaults to `mariadb`.

  - `mariadb_service_description` - A long-form description of
    the service, for use in both console and web-based UIs.

    Defaults to `A dedicated MariaDB instance, deployed
    on-demand.`

  - `mariadb_service_tags` - The list of tags to apply to all
    new instances of this service.

    Defaults to `blacksmith`, `mariadb`, and `dedicated`. If
    you specify this, and you want the defaults too, you have to
    provide them explicitly.

  - `mariadb_service_limit` - An upper limit on the number of
    service instances _total_ that can be provisioned, regardless
    of per-plan limits. `0` (the default) imposes no global
    limit.

  Example configuration:
  ```yaml
  mariadb_plans:
    standalone:
      type: standalone
      vm_type: small
      network: services
      disk: 8_192
      limit: 10
  ```

#### Kubernetes

- `kubernetes` (Blacksmith Forge) - Enables the Blacksmith Service
  Broker to deploy Kubernetes container orchestration clusters.

  Activating this feature also activates the following parameters:

  - `kubernetes_plans` - A YAML fragment that contains the set of
     Cloud Foundry Kubernetes service plans to offer.

  - `kubernetes_service_name` - The name of the service, to be
    shown in the services marketplace.

    Defaults to `kubernetes`.

  - `kubernetes_service_id` - A globally unique (internal)
    identifier for this service.

    Defaults to `kubernetes`.

  - `kubernetes_service_description` - A long-form description of
    the service, for use in both console and web-based UIs.

    Defaults to `A dedicated Kubernetes cluster, deployed
    on-demand.`

  - `kubernetes_service_tags` - The list of tags to apply to all
    new instances of this service.

    Defaults to `blacksmith`, `kubernetes`, and `dedicated`. If
    you specify this, and you want the defaults too, you have to
    provide them explicitly.

  - `kubernetes_service_limit` - An upper limit on the number of
    service instances _total_ that can be provisioned, regardless
    of per-plan limits. `0` (the default) imposes no global
    limit.

  Example configuration:
  ```yaml
  kubernetes_plans:
    small:
      type: cluster
      master:
        vm_type: medium
        network: services
        disk: 8_192
      workers:
        vm_type: medium
        network: services
        disk: 16_384
        instances: 3
      limit: 5
  ```

### Additional Features

- `shield-backups` - Enables automatic Blacksmith Service backups
  via S.H.I.E.L.D. scheduled backups.

  This feature requires the `shield` CLI to be available in the
  instance where `genesis deploy` is invoked.

- `broker-tls` - Enables TLS for the Blacksmith broker API and web UI.

- `resolute` - **Experimental.** Deploys the Blacksmith broker VM on the
  `ubuntu-resolute` stemcell instead of the default. See
  [Ubuntu Resolute Stemcells](#ubuntu-resolute-stemcells).

- `cf-route-registrar` - Registers the Blacksmith broker with Cloud Foundry
  routes, for easier access from applications.

- `cf-integration` - Points the broker at the Cloud Foundry API of the CF
  deployment in the same environment, using the API domain and admin
  credentials from that deployment's exodus data. The broker uses this
  connection to reconcile service instances with Cloud Foundry.

  Activating this feature also activates the following parameters:

  - `cf_cacert` - The PEM encoded CA certificate that signs the CF haproxy
    (or router) certificate, so the broker can verify the CF API. It defaults
    to empty, which is right when the certificate is publicly trusted. When
    the CF deployment uses the cf kit's `self-signed` feature, the kit hands
    the broker that CA by itself, as the `cf-haproxy-ca` feature below
    describes, so there is no need to paste the CA here.

  - `cf_skip_ssl_validation` - Set to `true` to have the broker skip TLS
    verification of the CF API. Prefer `cf_cacert`; this is for development
    only. Defaults to `false`.

- `cf-haproxy-ca` - Hands the broker the CF deployment's self-signed haproxy
  CA, so it can verify the CF API that `cf-integration` points it at. The
  kit turns this feature on by itself when `cf-integration` is active and the
  exodus record of the `<env>-cf` deployment says `self-signed: true`, which
  is what the cf kit records when it generates the haproxy CA, so an
  environment file does not need to list it. We can still name the feature
  explicitly, and then the deploy stops with a clear message when the CF
  exodus record is missing, as described below. When the exodus record is
  missing, unreadable, or says the haproxy certificate is not self-signed, or
  when it has no `vault_base`, the kit adds nothing to the manifest and does
  not fail, so an environment without Cloud Foundry still deploys.
  Genesis keeps that CA in vault, under the `vault_base` the CF deployment
  records in its exodus data, as `haproxy_ca:certificate`, so the kit reads
  `vault_base` from the exodus record of the `<env>-cf` deployment and
  renders a vault reference to it; Genesis then entombs the value into this
  deployment's CredHub at deploy time. When the feature is named in the
  environment file, the deploy stops with a clear message when that exodus
  record or its `vault_base` is missing, which means the Cloud Foundry has not
  been deployed yet. Requires `cf-integration`, or
  `ocfp`, which implies it. To supply a PEM bundle instead, set `cf_cacert`;
  it wins over the vault reference.

### CredHub cleanup on deprovision

When Blacksmith deprovisions a service instance, the director deletes the instance's BOSH deployment, but it leaves behind the variables it generated for that deployment in its CredHub. For a Valkey instance that is the instance's TLS certificate and private key. Those variables stay in CredHub, and monitoring tools such as Doomsday keep tracking them until they expire. With cleanup on, the broker deletes them once the director confirms the deployment is gone.

Cleanup is on by default whenever the director is external, which means the environment uses `external-bosh` or `ocfp`. The internal director has no CredHub to clean, so the kit switches cleanup off for it. On an external director we can switch cleanup off ourselves with the `skip-credhub-cleanup` feature. The `credhub-cleanup` feature name is deprecated and does nothing now, so we can remove it from our env files.

Blacksmith deletes only variables under the dead deployment's own path, which is `/<director name>/<deployment name>/`. It refuses to clean up unless the deployment name ends in the service instance GUID, starts with a plan from the current catalog, and is not the broker's own deployment. It never touches the broker's own variables, such as the services CA. A cleanup failure never fails or slows the deprovision. It writes only a log line that says what was left behind and what to check.

Blacksmith also acts only on instances that Cloud Foundry asked it to deprovision. If someone deleted a deployment by hand, its variables stay in CredHub, and the broker logs the names so we can decide what to do with them.

- `skip-credhub-cleanup`
  Turns cleanup off for an external director. Nothing else needs to change in the env file.

- `credhub_cleanup.sweep`
  Controls the hourly sweep for older orphaned variables. The value must be `off`, `dry-run`, or `delete`, and it defaults to `dry-run`, where the broker logs what it would delete and deletes nothing, so we suggest reading a dry run before we switch to `delete`. A pass handles at most ten deployments, and it considers only instances whose deprovision request was recorded at least two hours ago.

- `credhub_cleanup.client_id`
  The UAA client the broker uses. It defaults to the `blacksmith_credhub_client_id` in the director's exodus data, which is `blacksmith_credhub`.

- `credhub_cleanup.url`
  The CredHub URL. It defaults to the `credhub_url` in the director's exodus data.

- `credhub_cleanup.ca_cert`
  The CA, or pinned server certificate, for CredHub. It defaults to the `blacksmith_credhub_ca_cert` in the director's exodus data.

The director name the broker uses comes from the `blacksmith_credhub_director_name` in the director's exodus data. The broker checks that it matches the name the director reports before it builds any path.

#### The UAA client

The BOSH kit creates the `blacksmith_credhub` UAA client when we deploy the director with its `blacksmith-integration` feature, and it publishes the client's connection details in the director's exodus record. The Blacksmith kit reads them from there, so we do not create the client or store its secret by hand. The record holds five keys. They are `credhub_url`, `blacksmith_credhub_client_id`, `blacksmith_credhub_client_secret`, `blacksmith_credhub_ca_cert`, and `blacksmith_credhub_director_name`.

If any of those keys is missing, the deploy warns and names each missing key. Cleanup stays unwired, so the broker deletes nothing from CredHub until the keys exist. The fix is to redeploy the director with a BOSH kit release that publishes them, and then redeploy Blacksmith.

The client has the `credhub.read` and `credhub.write` authorities, and we should be clear about what that lets it reach. The director's CredHub has access control off, so the client can read, write, and delete every credential on that CredHub, including those of other deployments. What limits it is the broker's code guard, because the broker's CredHub client can only find by path and delete by exact name. The client's tokens last 300 seconds.

At the end of a deploy that wired cleanup, the kit requests a token for this client with the secret from the exodus record, and it prints a warning without failing the deploy when it cannot get one.

#### Reading the failure lines

Every failure line names the deployment, the service instance, and the credential name or path involved. It also says that the deprovision itself succeeded, lists the likely causes, and gives the `credhub delete -n <name>` command that removes the variable by hand. These are the lines we are most likely to see.

- A UAA 401 usually means the director's UAA has no `blacksmith_credhub` client, or its secret does not match the one in the exodus record, which happens when the director was deployed with a BOSH kit that predates the client. We redeploy the director with a current BOSH kit release.

- A CredHub 401 after a token refresh usually means CredHub does not trust the UAA that issued the token.

- A CredHub 403 means the client lacks `credhub.write`, or someone turned access control on without a permission for the client.

- A TLS error that names x509 usually means the CA in `credhub_cleanup.ca_cert` no longer matches the certificate CredHub presents, which happens after the director rotates its CredHub certificate. When we use the default from the director's exodus data, redeploying Blacksmith after the director picks up the new CA.

- A refusal from the guard means nothing was deleted, and the line names the rule that failed, which usually means the guard did its job.

- A line that says no deprovision request is on record means the deployment was probably deleted by hand, so the listed names need a manual cleanup if the service instance is also gone from Cloud Foundry.

### Certificate management

Blacksmith can track the TLS certificates of the service instances it manages, and it can rotate them. Three parameters switch these abilities on and off, and each one maps to a property of the `blacksmith` job.

- `certificate_inventory`
  Defaults to `true`. It turns on the certificate inventory, which scans the broker's director for the certificates that service instances use and shows when each one expires. Setting it to `false` stops the scans.

- `certificate_rotation`
  Defaults to `false`. It lets Blacksmith regenerate the leaf certificates of service instances in the director's CredHub and apply them by redeploying the instance, which is the normal way. Rotation reads the same `blacksmith_credhub` keys in the director's exodus data that CredHub cleanup uses, so the director must be deployed with a BOSH kit release that publishes them, as described under "The UAA client" above. Without those keys the broker cannot reach CredHub, and rotation cannot work. The `skip-credhub-cleanup` feature and an internal director also leave the broker without a CredHub connection, so rotation cannot work there either, and the deploy warns us when that happens.

- `certificate_patch_in_place`
  Defaults to `false`. It adds a second way to apply a rotation, which writes the new certificate and key straight onto each VM and restarts only the processes that use them. It requires `certificate_rotation` to be `true`, and it does nothing while rotation is off. Patching in place is a temporary repair, because BOSH can restore the old certificate until the instance converges. We should use it only when a redeploy is too slow or too risky right now, and we should converge the instance afterward.

For example, to turn on rotation for one broker and leave patching off, we set this in the environment file.

```yaml
params:
  certificate_rotation: true
```

### Running commands on service nodes

Blacksmith can run a command on the nodes of a service deployment. Three parameters control that ability, and each one maps to a property of the `blacksmith` job.

- `commands_enabled`
  Defaults to `true`. Setting it to `false` turns the Run command feature off, so the broker refuses every command request.

- `commands_allow_root`
  Defaults to `false`, so a command that asks to run as root is refused, and the root choice under "Run as" stays greyed out in the broker UI. Setting it to `true` lets a command run as root. It has no effect while `commands_enabled` is `false`.

- `director_workers`
  Unset by default, which leaves the broker on its own default of 4, the worker count of the BOSH director the kit deploys. When we set it, it must be a whole number of 2 or more. Blacksmith uses it to bound how many commands run at once, so we set it only when the director has a different number of workers.

The release also has a `commands.credential.key` property, which adds a second secret credential to every command request. The kit does not set it yet, because it has no generated secret to fill it from.

For example, to switch commands off for one broker, we set this in the environment file.

```yaml
params:
  commands_enabled: false
```

#### Running a command as root

A command that runs as `vcap` can't gain privileges. The broker starts it with the no-new-privileges flag set, so `sudo`, `su`, and every other setuid program fail inside it. The failure from `sudo` reads like this:

```
sudo: The "no new privileges" flag is set, which prevents sudo from running as root.
```

This differs from `bosh ssh`, where `sudo` works because the director creates a temporary `bosh_*` user with passwordless sudo. Run command deliberately steps down to `vcap` with no new privileges, so that `commands_allow_root: false` keeps root off.

When a command needs privileges, we choose root under "Run as" and leave `sudo` out of the command, because the command is already running as root. Root is off until we turn it on. Until we set `commands_allow_root` in the environment file and redeploy, the choice stays greyed out and the broker refuses any request for it.

```yaml
params:
  commands_allow_root: true
```

Root deserves care. A root command can change anything on the VM, and nothing the broker does can contain what it starts. We recommend `vcap` whenever it can do the job, and most service maintenance can, because the service tools under `/var/vcap/packages` work fine as `vcap`.

## Ubuntu Resolute Stemcells

The kit deploys the broker on its default stemcell, which is `ubuntu-noble`, unless we ask for something else. Adding the `resolute` feature moves the broker VM onto `ubuntu-resolute`.

```yaml
kit:
  features:
  - ocfp
  - redis
  - resolute

params:
  stemcell_version: "0.184"
```

The feature is experimental, so we recommend trying it on a canary environment first. It sets the stemcell `os` to `ubuntu-resolute`, and `stemcell_version` still selects the version, which defaults to `latest`. We pin it to a resolute version such as `"0.184"`, so that a newer upload for another operating system is never picked up by accident. The feature works the same with or without `ocfp`. Because the feature owns the stemcell os, an environment that sets `params.stemcell_os` to anything else is refused, and so is an environment that sets `params.stemcell_os` to `ubuntu-resolute` without turning the feature on.

The feature also pins the bpm release to 1.4.41. Older bpm releases bundle a tini package that fails to compile on resolute, so the default bpm pin cannot be used there. Environments that leave the feature off keep the current bpm pin.

When the `shield-agent` feature is also on, the shield release it pins (8.8.4) calls `chpst`, so the feature pins shield 9.4.1 instead, which replaces `chpst` with `setpriv`. The environment file needs no extra parameters, and without `shield-agent` nothing changes.

When the `valkey` feature is also on, valkey instances need valkey-forge 1.3.4 or later, because earlier releases call `chpst` or default to a bpm release that does not compile on resolute, so the feature pins valkey-forge 1.5.0 instead, and that release defaults the service instances to bpm 1.4.41. The environment file needs no extra parameters, and without `valkey` nothing changes.

Before the first deploy we need to do two things on the director.

- Upload the resolute stemcell to the director that deploys the broker, since both the compilation VMs and the broker VM need it.

- Make sure the director's runtime config carries bosh-dns 1.39.31 or later. Earlier bosh-dns releases do not run on resolute.

Resolute ships without runit, so the `chpst` command is missing. The Blacksmith release does not use runit, which is why the broker VM runs on resolute, but a release whose start script drops privileges with `chpst` hangs there. We should check any job we add to the broker deployment for `chpst` before we move it to resolute.

The feature moves only the broker VM and the stemcell the kit itself names. Service instances are deployed by the Blacksmith broker through the director, using the stemcell that each forge asks for, and the kit does not set that for every forge. The valkey, redis, and rabbitmq forges all receive the same `stemcell_os` and `stemcell_version` as job properties, so their instances follow the feature, provided the forge release reads those properties. For redis and rabbitmq, `redis_stemcell_version` and `rabbitmq_stemcell_version` still take precedence over `stemcell_version`. The postgresql, mariadb, and kubernetes forges are not passed the operating system, so their instances use whichever one the forge release declares. For those forges we have to confirm that the forge release supports resolute and that a matching stemcell is on the director before we offer the plan. Without `ocfp`, the broker uploads the stemcells in `params.stemcells` to its internal director. The IaaS defaults in the kit are jammy stemcells, except on vSphere, which uses bionic, so without `ocfp` we also set `params.stemcells` to a resolute stemcell.

## Cloud Configuration

By default, Blacksmith uses the following VM types/networks/disk
pools from your cloud config. Feel free to override them in your
environment, if you would rather they use entities already
existing in your cloud config:

```
params:
  network:   blacksmith
  vm_type:   blacksmith
```

When the `valkey` forge is enabled and the kit generates this deployment's
cloud config (the `ocfp` feature), it also emits a bare `z1` availability
zone. The forge plans default their instance groups to `z1`, while the
director only defines `<env>-z1`, `<env>-z2`, and so on, so without this
zone the default plans could not deploy. That zone mirrors the cloud
properties of one of the director's own zones. On Proxmox the forge VMs
therefore inherit that zone's `target_node` pin instead of landing wherever
the CPI's placement scorer picks, and on vSphere they inherit its datacenter
and cluster. By default the kit mirrors `<env>-z1`. Set `params.forge_az` to
mirror another zone, naming it in the short form (`z2`), by its full name
(`<env>-z2`), or by its key in the OCFP configuration (`pveb`):

```
params:
  forge_az: z2
```

## Available Addons

- `open` (alias `o`) - Opens the Blacksmith Web Management Console in your browser.

  This web interface provides an at-a-glance summary of all the salient bits of the Blacksmith broker deployment, the service catalog, quotas, and deployed service instances.

  This interface is protected by HTTP basic authentication, and this addon takes that into account, without bothering you.

- `register` (alias `re`) - Register this Blacksmith Broker with a Cloud Foundry instance (deployed by Genesis). It takes an optional Cloud Foundry environment name, and that name defaults to this environment's own name. The addon reads the Cloud Foundry connection details from the exodus data stored under that name. It syncs the Blacksmith services CA certificate only when the environment enables `broker-tls`, `rabbitmq-tls`, `redis-tls`, or `valkey-tls`, and it skips that step otherwise.

  It enables service access for every service in the Cloud Foundry catalog. If the service broker is already registered, this will run update-service-broker instead.

- `bosh` (alias `bo`) - Prints shell export lines for the Blacksmith (Internal) BOSH director, namely BOSH_ENVIRONMENT, BOSH_CA_CERT, BOSH_CLIENT, and BOSH_CLIENT_SECRET. It runs no command. The output holds a secret, so the usual way to use it is `eval "$(genesis <env> do bosh)"`.

  This is for the times when the broker isn't answering, or when we need something the broker has no `/b/` route for. After the eval, our own BOSH CLI can talk to the director.

- `boss` (alias `b`) - Runs `boss`, a command-line utility for interacting directly with Blacksmith via the Open Service Broker API, without needing a Cloud Foundry instance.

  This requires that `boss` is already installed. We can get `boss` from https://github.com/blacksmith-community/boss/releases.

- `curl` (alias `cu`) - Run arbitrary HTTP requests against the Blacksmith Broker and its API, as in `genesis <env> do curl <path>`. This is very useful for troubleshooting weird Blacksmith issues. The `/b/status` and `/v2/catalog` endpoints are useful.

## Examples

Deploying Blacksmith with a vSphere director:

```
---
kit:
  name:    blacksmith
  version: 5.6.7
  features:
    - vsphere

params:
  env: acme-us-east-1-prod

  ip: 10.0.134.4

  shareable: true

  # vSphere
  vsphere_ip:         10.0.0.254
  vsphere_datacenter: prod-esx-01
  vsphere_clusters:
    - cf1

  vsphere_ephemeral_datastores:
    - vol20
    - vol21
    - vol22
    - vol23

  vsphere_persistent_datastores:
    - san1
    - san3
```

Deploying Blacksmith with a STACKIT director:

```
---
kit:
  name:    blacksmith
  version: 5.6.7
  features:
    - stackit
    - postgresql

params:
  env: acme-stackit-prod

  ip: 10.0.134.4

  shareable: true

  # STACKIT
  stackit_auth_url: https://keystone.api.stackit.example.com:5000/v3
  stackit_region:   region1
  stackit_ssh_key:  blacksmith-key
  stackit_default_security_groups:
    - default
    - blacksmith-sg
```

Since Blacksmith has its own internal BOSH director, you need to
supply a cloud configuration, and stemcells. Here's an example for vSphere:

```
  cloud_config:
    azs:
      - name: z1
        cloud_properties:
          datacenters:
            - name: prod-esx-01
              clusters:
                - cf1: {}

    networks:
      - name: services
        type: manual
        subnets:
          - range: 10.254.0.0/16
            gateway: 10.254.0.1
            az: z1
            cloud_properties:
              name: VMNetwork

    vm_types:
      - name: small
        cloud_properties:
          cpu:  2
          ram:  2_048
          disk: 8_192

      - name: medium
        cloud_properties:
          cpu:   4
          ram:   8_192
          disk: 32_768

    compilation:
      workers: 3
      reuse_compilation_vms: true
      az: z1
      vm_type: small
      network: services
```

And here's a cloud config example for STACKIT, showing the 1:1 correspondence between networks and subnets:

```
  cloud_config:
    azs:
      - name: z1
        cloud_properties: {}

    networks:
      - name: services
        type: manual
        subnets:
          - range: 10.10.0.0/24
            gateway: 10.10.0.1
            az: z1
            cloud_properties:
              net_id: subnet-services-id-123456

      - name: data
        type: manual
        subnets:
          - range: 10.10.1.0/24
            gateway: 10.10.1.1
            az: z1
            cloud_properties:
              net_id: subnet-data-id-123456

    vm_types:
      - name: small
        cloud_properties:
          instance_type: small
          root_disk_size_gb: 10

      - name: medium
        cloud_properties:
          instance_type: medium
          root_disk_size_gb: 20

    compilation:
      workers: 3
      reuse_compilation_vms: true
      az: z1
      vm_type: small
      network: services
```

Example PostgreSQL service offering plans:

```
  postgresql_plans:
    standalone:
      type:    standalone
      vm_type: small
      network: services
      disk:    8_192
      limit:   10

    small-cluster:
      type:    cluster
      vm_type: medium
      network: services
      disk:    8_192
      limit:   3
```

## History

Version 0.2.0 was the first version to support Genesis 2.6 hooks
for addon scripts and `genesis info`.