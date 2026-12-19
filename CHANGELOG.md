# Changelog

## v1.6.5

This release puts the PostgreSQL forge's plans on ubuntu-noble. The kit now passes its stemcell settings to the forge and pins postgresql-forge 0.4.1, so a new PostgreSQL instance no longer asks the director for an ubuntu-bionic stemcell. The release also adds the forge networks, zones, and disk type that several forges expected to find in the cloud config, and it fixes a handful of addon and manual defects.

### Upgrading

- **PostgreSQL forge 0.4.1 on ubuntu-noble**

  The kit now pins postgresql-forge 0.4.1 and passes `stemcell_os` and `stemcell_version` to its plans job. Both come from the environment's `params:` section and default to `ubuntu-noble` and `latest`, the same defaults the valkey forge uses. Forge 0.4.0 hardcoded `ubuntu-bionic` in its plan templates, so a provision failed on a director that holds no bionic stemcell. We don't have to touch an environment file to pick this up, but the director needs a noble stemcell before the next PostgreSQL provision. An environment that sets `stemcell_os` gets that value in its PostgreSQL plans as well. Instances that already run keep their stemcell until they're updated.

- **Genesis 3.2.0 is the minimum**

  The kit now declares `genesis_version_min: 3.2.0`. The hooks already refused to run on anything older, so an older Genesis used to pass the kit check and then fail partway through a deploy. A packaged 3.2.0 release candidate sorts below 3.2.0 and now fails the kit check too.

- **The cf-haproxy-ca feature can turn itself on**

  When cf-integration is active and the CF deployment's exodus data records `self-signed: true` with a `vault_base`, the kit adds the cf-haproxy-ca feature without our naming it in the environment file. A deploy can therefore show the CF haproxy CA appearing in the broker's CF settings. An environment without CF, or without that exodus key, deploys as before.

### Bug fixes

- **Forge networks, zones, and a default disk type in the cloud config**

  The supplemental cloud config now builds the bare `postgresql-service`, `mariadb-service`, and `kubernetes-service` networks, each with a `z1` zone, alongside the existing valkey, redis, and rabbitmq networks. It also adds a bare `default` disk type beside the `default` VM type. Before this, a provision of those forges failed with an unknown network or disk type. The PostgreSQL and Kubernetes cluster plans are pinned to `z1`, which matches the network the broker provides, as the valkey cluster plan already was.

- **The shareable parameter works under ocfp**

  The manual names the parameter `shareable`, but the ocfp overlay read `blacksmith_sharable`, so the documented setting did nothing. The overlay now reads `shareable` first and keeps `blacksmith_sharable` as a fallback.

- **The PVE stemcell pin reaches the manifest**

  Under the ocfp feature the blueprint now loads `ocfp/<iaas>/stemcell.yml` when the kit ships one. Today only PVE has that file, and it pins the environment to ubuntu-noble. The resolute feature still overrides it.

- **The boss addon connects**

  The boss addon exported `BOSS_*` variables, but boss reads `BLACKSMITH_URL`, `BLACKSMITH_USERNAME`, and `BLACKSMITH_PASSWORD`. The addon now exports the names boss reads, so `genesis <env> do boss` reaches the broker.

- **The register addon uses its CF environment argument**

  The register addon advertised an optional CF environment name and then ignored it. The argument now names the CF environment, and without one the addon uses the environment's own name.

- **The rabbitmq-autoscale forge reads the CF exodus data**

  The forge built its CF path from the secrets mount, so its lookups of the CF system domain and credentials missed. It now builds the path from the exodus mount, as the rest of the kit does.

### Documentation

- **Defaults and addon calls in the manual**

  The manual now gives `ubuntu-noble` and `latest` as the stemcell defaults, writes addon calls in the `genesis <env> do <addon>` form, puts the curl path before its options, and explains that the register addon syncs the services CA only when a TLS feature is on. The plugins guide follows the task ID that an update returns, and the stray `hooks/new.pm.wip` draft is gone.

## v1.6.4

This release moves the Blacksmith BOSH release to 2.7.2, which brings the broker to v1.8.2. Operators get a navigation rail, phone layouts, a clearer Activity view, and a Run command screen that explains root and sudo. The manual also gains a section on running a command as root.

### Upgrading

- **Blacksmith BOSH release 2.7.2**

  The kit now pins blacksmith-boshrelease 2.7.2, which bumps the broker to v1.8.2. The kit makes no parameter changes, so we don't have to touch an environment file when we move from v1.6.3. Root commands stay off until we set `commands_allow_root: true` in the environment file's `params:` section and redeploy, and a command that runs as vcap can't use `sudo`. The full list is in the release notes at https://github.com/blacksmith-community/blacksmith-boshrelease/releases/tag/v2.7.2.

### Improvements

- **A navigation rail and phone layouts**

  A single left rail replaces the tab strips, tables become labelled cards on a phone, and touch controls are large enough to tap. The console can also be installed on a home screen.

- **A clearer Activity view**

  Every job page shares one summary table. Each node links to its instance and VM row, and a failed node states its exit status, the user it ran as, and the error lines that matter.

- **Run command output in order**

  A command's error stream now arrives in the same stream as its output, in the order the command wrote it.

### Documentation

- **Running a command as root**

  The manual now has a Running a command as root section. It explains that a command that runs as vcap can't use `sudo`, quotes the error so we can find it, and says to choose root without `sudo` for privileged work. It also notes that the root choice stays greyed out until we set `commands_allow_root: true`.

## v1.6.3

This release moves the create-env stemcell pins to a newer ubuntu-jammy stemcell.

### Upgrading

- **Create-env stemcells on ubuntu-jammy 1.1517**

  The create-env stemcell pins for AWS, Azure, Google, OpenStack, and STACKIT move from ubuntu-jammy 1.181 to 1.1517. The kit makes no parameter changes, so we don't have to touch an environment file when we move from v1.6.2.

## v1.6.2

This release moves the Blacksmith BOSH release to 2.7.1, which brings the broker to v1.8.1. Operators get a status endpoint that reports real health, clearer Run command screens, and a more reliable console terminal.

### Upgrading

- **Blacksmith BOSH release 2.7.1**

  The kit now pins blacksmith-boshrelease 2.7.1, which bumps the broker to v1.8.1. The kit makes no parameter changes, so we don't have to touch an environment file when we move from v1.6.1. Anything that polls the broker's `/b/status` endpoint should expect an unhealthy director or Vault to show up there now, with the same 200 response as before. The full list is in the release notes at https://github.com/blacksmith-community/blacksmith-boshrelease/releases/tag/v2.7.1.

### Bug fixes

- **The status endpoint reports real health**

  The broker's `/b/status` endpoint now returns the real build version and checks the director and Vault, so it no longer says everything is connected while one of them is down. A sealed Vault is reported as sealed.

- **The Run command screens explain themselves**

  Max in flight is now a choice that goes up to what the director allows. The Run button says why it is waiting, and the confirmation label shows the exact phrase to type, in quotes.

- **The console terminal recovers from a failed start**

  A terminal tab that fails to start offers Reconnect and stays marked as failed after a reload.

- **Redis connections keep their earlier behavior**

  The broker's Redis clients behave as they did before the move to go-redis v9. Older Redis nodes, connections that name a database in a `tls_uri`, and nodes that go silent all work as they did in v1.8.0.

## v1.6.1

This release moves the kit's pins for the valkey, redis, and rabbitmq forges to current releases. The kit already passed the broker's stemcell OS and version to the redis and rabbitmq forges in v1.6.0, but the forge releases it pinned never read them. The new pins do, and the old pins also lacked every other forge change made since, so deployments received older plan templates than the forges now ship.

### Upgrading

- **Forge release pins**

  The valkey forge moves from 1.4.0 to 1.5.0, the redis forge from 1.4.4 to 1.5.0, and the rabbitmq forge from 1.5.1 to 1.6.0. All three pins now use a sha256 checksum. This release needs no parameter changes, so we don't have to touch an environment file. A forge pin only affects service instances we provision or update afterwards, so existing instances keep their manifests until then.

- **Redis and RabbitMQ instances follow the broker's stemcell OS**

  Redis forge 1.5.0 and rabbitmq forge 1.6.0 read the `stemcell_os` and `stemcell_version` properties that the kit already passes, where the plans in the earlier forge releases hardcoded ubuntu-jammy. The OS comes from the `stemcell_os` parameter, which defaults to ubuntu-noble and can also be ubuntu-resolute. Redis and rabbitmq instances we provision or update after this release move from ubuntu-jammy to the broker's stemcell OS, so updating an existing instance replaces its VMs on the new stemcell. The older `rabbitmq_stemcell_version` parameter still takes precedence for the rabbitmq version.

- **RabbitMQ route registration**

  Rabbitmq forge 1.6.0 registers routes whenever `route_registrar` is on, so the route registrar job no longer depends on autoscaling being on. Plans that set the NATS client certificate and key keep the certificate-based NATS configuration, and plans without them use the CredHub paths for NATS.

### New features

- **Classic credential plans for valkey**

  Valkey forge 1.5.0 adds the standalone-classic and cluster-classic plans. They deploy the same Valkey as the standalone and cluster plans, but a binding receives only the shared password, for applications that cannot use per-binding ACL users. The kit doesn't offer these plans by default, so we opt in by adding them to `valkey_plans`, and since that parameter replaces the default list, we repeat the plans we already offer. The Valkey section of MANUAL.md has a complete example.

### Bug fixes

- **RabbitMQ plans start without autoscaling**

  Rabbitmq forge 1.6.0 colocates bpm in every plan, so the default standalone plan starts. It also renders when route registration is on without autoscaling, closes the plaintext MQTT, STOMP, and web listeners when TLS is on, and gives bindings an api_url that Blacksmith can reach.

- **Redis and rabbitmq plans render without a stemcell property**

  Both forges now default the service.stemcell property to latest, where before rendering the plans failed when nothing set it.

- **Redis pre-start scripts stop on failure**

  The standalone-6 and standalone-7 pre-start scripts run under `set -eu`, so a failed certificate step no longer goes unnoticed.


## v1.6.0

This release moves the Blacksmith BOSH release to 2.7.0, which brings the broker to v1.8.0. It adds switches for the broker's certificate features and for the Run command operation, gives the redis and rabbitmq forges their own service networks and the broker's stemcell, and makes a failed CA sync fail the deploy.

### Upgrading

- **Blacksmith BOSH release 2.7.0**

  The kit now pins blacksmith-boshrelease 2.7.0, which bumps the broker to v1.8.0. The release turns the certificate inventory on by default and keeps rotation off, and it accepts only a real true or false for its switches. The kit makes no parameter changes that we have to answer, so we don't have to touch an environment file when we move from v1.5.0. The full list is in the release notes at https://github.com/blacksmith-community/blacksmith-boshrelease/releases/tag/v2.7.0.

- **A failed CA sync now fails the deploy**

  A failed `blacksmith_services_ca` sync used to print a warning and let the deploy exit successfully, although service provisioning then failed with a CredHub 404. The deploy now stops with the child command's real error. The message says the BOSH deployment itself succeeded, so we don't redeploy, and it names the retry command, `genesis <env> do register`, which needs no arguments and is safe to repeat.

### New features

- **Certificate switches**

  Three new parameters control the broker's certificate features. `certificate_inventory` defaults to true, and `certificate_rotation` and `certificate_patch_in_place` default to false. Rotation regenerates leaf certificates through the CredHub connection that the cleanup wiring provides, so the blueprint now warns when rotation is on and that connection is missing, which happens with `skip-credhub-cleanup`, an internal director, or missing exodus keys. It also warns when patching in place is on while rotation is off, because patching does nothing then. The manual describes each switch.

- **Run command switches**

  Three new parameters control the broker's Run command operation. `commands_enabled` defaults to true, and setting it to false makes the broker refuse every command request. `commands_allow_root` defaults to false, so a command that asks to run as root is refused, and it has no effect while commands are disabled. `director_workers` is unset by default, which leaves the broker on its own default of four, and when we set it, it must be a whole number of 2 or more. We set it only when the director has a different number of workers. The release also has a `commands.credential.key` property that adds a second credential to every command request, but the kit doesn't fill it, so we can set it only through the release itself. The manual describes each parameter.

- **A small vm_type for forge instances**

  Forge service plans can now pick `vm_type: small` for instances that need less than the default size. On PVE the size comes from the `pve_service_small_cpu`, `_ram`, and `_disk` settings, which default to one CPU, 1024 MB of memory, and 8192 MB of disk, and the other CPIs get their nearest small instance type. The default vm_type is unchanged.

- **Service networks for the redis and rabbitmq forges**

  The kit used to generate a service network only for the valkey forge, so the redis and rabbitmq forges had no network unless we uploaded a supplemental cloud config. The kit now generates one for each of the three forges and defines the bare z1 availability zone when any of them is on. A valkey-only deploy generates the same cloud config as before.

### Bug fixes

- **The redis and rabbitmq forges receive the broker's stemcell**

  Only the valkey forge got the broker's stemcell OS and version, while the redis and rabbitmq jobs got just a version. Both now receive `stemcell_os` and `stemcell_version` the way valkey does, and the older `redis_stemcell_version` and `rabbitmq_stemcell_version` parameters still take precedence.

- **The small vm_type renders on every CPI**

  The small vm_type had cloud properties only for OpenStack, AWS, STACKIT, and PVE, so it rendered empty on Azure, Google, and vSphere. It now has a size on each of them, and a test runs the real selector for every CPI.

- **A deploy with all three forges no longer dies**

  A deploy with the valkey, redis, and rabbitmq features all on died with "Modification of a read-only value attempted", because the cloud-config hook looped over constants in a way that aliased `$_` to read-only values. The hook now walks the features with a lexical variable.

## v1.5.0

This release moves the Blacksmith BOSH release to 2.6.0, which lets the broker's upgrade feature move service instances to new release versions.

### Upgrading

- **Blacksmith BOSH release 2.6.0**

  The kit now pins blacksmith-boshrelease 2.6.0, which bumps the broker to v1.7.0. The kit makes no parameter changes, so we don't have to touch an environment file when we move from v1.4.1. The full list is in the release notes at https://github.com/blacksmith-community/blacksmith-boshrelease/releases/tag/v2.6.0.

### New features

- **Upgrades can move service instances to new release versions**

  An upgrade task used to move service instances only to a new stemcell. A task can now also name target versions of BOSH releases, such as a new valkey-forge or bpm, and the broker sets those versions in each instance's manifest before it redeploys that instance. The upgrade tab in the broker's UI offers the releases that each deployment runs. The broker never uploads a release, so we have to upload each target version to the director before we start the upgrade.

### Bug fixes

- **The broker names noble and resolute stemcells correctly**

  The broker left the stemcell OS blank for a service instance on any stemcell newer than jammy, so the UI showed such a stemcell as "/<version>". Release 2.5.2 fixed this, and v1.5.0 is the first kit release to carry that fix.

- **Overlapping upgrades of one instance are refused**

  The broker now refuses to upgrade a service instance that another unfinished upgrade task already holds, because the later deploy would undo the earlier one's changes. It also answers an upgrade request it can't act on with a 400 instead of a 500.

## v1.4.1

This release moves the Blacksmith BOSH release to 2.5.1 and fixes the `curl` addon.

### Upgrading

- **Blacksmith BOSH release 2.5.1**

  The kit now pins blacksmith-boshrelease 2.5.1, which bumps the broker to v1.6.1. Against a director that answers over HTTP/1.1, the broker in 2.5.0 answered 500 to a restart, stop, start, or recreate even though the director ran it, and release 2.5.1 fixes that. No kit parameter changes.

### Bug fixes

- **The `curl` addon works again**

  The addon passed the broker's username, password, URL, and path to curl a second time as extra URLs, so every `genesis do <env> -- curl <path>` failed with "URL rejected: No host part". It now passes curl only the options given after the path. The bug dates from v0.16.0.

## v1.4.0

This release moves the Blacksmith BOSH release to 2.5.0, turns on CredHub cleanup of deprovisioned service instances by default for external directors, and takes the bosh CLI out of the kit's hooks. It also adds an opt-in `resolute` feature and a `cf-haproxy-ca` feature. In addition, it fixes several problems that left forge service instances unable to deploy or deploying without TLS.

### Upgrading

- **Blacksmith BOSH release 2.5.0**

  The kit now pins blacksmith-boshrelease 2.5.0, which bumps the broker to v1.6.0. The broker no longer embeds the bosh CLI and talks to the director only through the director's REST API. The release now requires `bosh.ca_cert` and refuses to render its config without it, but kit users don't need to set anything, because the kit sets it from the director's CA in its default mode and from `params.external_bosh.cacert` in external mode. A test in the kit now refuses any blacksmith pin older than 2.5.0. The release also turns CredHub cleanup on by default in dry-run mode, quotes the values it writes into the broker config, and gives up on a BOSH task it cannot read for six hours. The full list is in the release notes at https://github.com/blacksmith-community/blacksmith-boshrelease/releases/tag/v2.5.0.

- **CredHub cleanup needs a BOSH kit release that does not exist yet**

  For an external director, which means an environment that uses `external-bosh` or `ocfp`, CredHub cleanup is now on by default. It reads its CredHub URL, client ID, client secret, CA, and director name from the director's exodus record at `<env>/bosh`. The CredHub URL comes from the director's `credhub` addon, which BOSH kit v4.1.0 already publishes. The other four keys are published only when the director uses its `blacksmith-integration` feature, and that change is on the BOSH kit's develop branch and in no BOSH kit release. The latest BOSH kit release is v4.1.0, which does not have it. Until a BOSH kit release newer than v4.1.0 ships and we redeploy the director with it, a deploy of this kit warns and names each missing key, the kit wires no CredHub connection, and the broker deletes nothing from CredHub. Nothing else about the deploy fails. Once the keys exist, we redeploy the director and then redeploy Blacksmith. We can also silence the warning by adding the `skip-credhub-cleanup` feature, which turns cleanup off.

- **CredHub cleanup starts in dry-run mode**

  When the wiring is complete, the sweep for orphaned variables only logs what it would delete. The broker deletes nothing in the sweep until we set `params.credhub_cleanup.sweep` to `delete`. The accepted values are `off`, `dry-run`, and `delete`, and while the wiring is on, the kit rejects anything else when it builds the blueprint. An internal director has no CredHub, so the kit leaves cleanup disabled for it.

- **The default stemcell is now ubuntu-noble**

  The default for `params.stemcell_os` moves from `ubuntu-jammy` to `ubuntu-noble` for the broker VM, in both the base manifest and the OCFP defaults. Valkey forge service instances move as well, by a different route. The valkey-forge release we pinned at v1.3.0 hardcoded jammy in its plan templates, and the kit passed it nothing. The kit now passes `params.stemcell_os` to the forge, and that parameter defaults to `ubuntu-noble`. An environment that relied on the old default and still wants jammy has to set `params.stemcell_os` itself.

- **The kit no longer runs the bosh CLI**

  None of the kit's hooks or manifests run the bosh CLI any more, so the pre-deploy hook no longer needs it on the host that runs `genesis deploy`. Genesis itself still uses the bosh CLI to deploy. The pre-deploy hook now reads the manifest with Genesis's own YAML loader instead of running `bosh int` and `spruce json`. When the manifest fails to load, the error names the manifest path and the likely cause, which is a file that is not valid YAML.

- **The bosh addon prints exports instead of logging in**

  `genesis do <env> bosh` no longer creates a BOSH alias or logs in. It prints shell `export` lines for `BOSH_ENVIRONMENT`, `BOSH_CA_CERT`, `BOSH_CLIENT`, and `BOSH_CLIENT_SECRET`, and runs no command. We use it as `eval "$(genesis do <env> bosh)"`, and then run the bosh CLI ourselves when the broker is not answering. The output holds the director's client secret. The addon reads `bosh_address`, `bosh_cacert`, `bosh_username`, and `bosh_password` from the exodus record, and it names any missing key along with the exodus path.

- **The SHIELD import goes through Genesis**

  The pre-deploy hook now merges the SHIELD import template with the hook's `spruce_merge` instead of a process substitution. When the merge fails, the import stops and the error names the template and the merge error. The merged document holds the SHIELD password, so the hook writes it to a temporary file with mode 0600, passes that file to `shield import`, and removes it whether or not the import succeeds. The `shield` CLI is still needed for that step.

- **Post-deploy advice and docs point at the broker API**

  The next-steps text no longer suggests `do visit`, which has no addon, and it no longer lists a step for reaching the internal director. It now suggests `do open` for the web UI, and it suggests the curl addon for `/b/tasks` and `/b/blacksmith/vms`, for example `genesis do <env> -- curl /b/tasks`. We rewrote the manual, the guides, and the RabbitMQ walkthroughs the same way. Steps that have no broker route, such as director job logs, `cck`, deleting an orphaned deployment, and uploading a release by hand, now sit under sections that load the director's details with `eval` and present those commands as our own tooling.

- **Genesis 3.2.0 is the minimum for the cloud-config hook**

  The cloud-config hook now requires Genesis 3.2.0, up from 3.1.0, because the forge zone described below uses `az_cloud_properties`.

- **PVE bridge and storage no longer fall back to lab literals**

  The cloud-config hooks used to read `pve_network_bridge` and `pve_disk_storage` from `bosh-configs.cpi` in the environment file and otherwise fell back to the literals `lvnet001` and `zfs-1`. They now resolve each setting from the environment file, then from the OCFP vault config under `cpi/pve`, which `ocfp vault populate` writes, and then from the Proxmox defaults `vmbr0` and `local-lvm`. An environment that depended on the old literals has to set them in its environment file or in the vault config. The hook fails with guidance if the value it resolves is empty.

- **Forges in OCFP environments now get TLS on the next deploy**

  Listing `ocfp` before `redis`, `valkey`, or `rabbitmq` in the features list used to drop `redis-tls`, `valkey-tls`, `rabbitmq-tls`, and `rabbitmq-dashboard-registration` without any warning, so those forges deployed in plaintext. The kit now expands the `ocfp` sub-features whatever the list order, so the next deploy of such an environment adds the TLS blocks and changes the manifest.

### What's new

- **CredHub cleanup wiring**

  Besides the default described above, the new `skip-credhub-cleanup` feature turns cleanup off for an external director. A `credhub-cleanup` feature name does nothing, and an environment file that lists it still validates and gets a deprecation notice. The post-deploy hook now checks that the cleanup client can get a token from the director's UAA, using the secret from the exodus record. If that check fails, it warns, and it tells us to redeploy the director with the current BOSH kit release. That check never fails a successful deploy. The parameters `params.credhub_cleanup.url`, `ca_cert`, and `client_id` override the exodus values. The client secret and the director name have no override and always come from the exodus record.

- **The `cf-haproxy-ca` feature**

  With `cf-integration` or `ocfp`, the new feature hands the broker the CF deployment's self-signed haproxy CA for its CF API connection. It reads `vault_base` from the sibling CF deployment's exodus record and references `haproxy_ca:certificate` there, and Genesis entombs the certificate into this deployment's own CredHub scope. If the record or its `vault_base` is missing, the hook stops and names the CF deployment and the exodus path. The feature is refused without `cf-integration` or `ocfp`. We can still set `params.cf_cacert` to a PEM bundle, which wins over the vault reference, and `params.cf_skip_ssl_validation` controls certificate verification for that endpoint. Environments that do not name the feature get the CA from `params.cf_cacert`, which defaults to empty, and they get `skip_ssl_validation` from `params.cf_skip_ssl_validation`, which defaults to false.

- **The opt-in `resolute` feature**

  The feature deploys the broker VM on the `ubuntu-resolute` stemcell and pins the bpm release to 1.4.41, the first version that compiles on resolute. With `shield-agent` it also pins shield 9.4.1, and with `valkey` it pins valkey-forge 1.4.0, because shield 9.4.0 and earlier and valkey-forge 1.3.2 and earlier call `chpst`, which resolute does not ship. The kit refuses a `params.stemcell_os` other than `ubuntu-resolute` when the feature is on, and it refuses `ubuntu-resolute` when the feature is off. Without the feature the default stays `ubuntu-noble`. The manual has a new section on Ubuntu Resolute Stemcells, and the kit now has spec environments for the default and resolute stemcells.

- **Forge zone, network, and VM type for valkey**

  With the `valkey` feature, the cloud config now defines the bare names the valkey forge's default plans use, which are a `z1` zone and a `valkey-service` network. It also defines a `default` VM type, and it does that whether or not the `valkey` feature is on. The `z1` zone copies the cloud properties of one of the director's own zones, so on Proxmox the forge VMs inherit that zone's host pin. `params.forge_az` chooses the zone to copy. It accepts the short form such as `z2`, the full name such as `<env>-z2`, or the zone's key in the OCFP configuration, and it defaults to `z1`. The valkey cluster plan is pinned to `z1` to match.

- **Stemcell parameters reach the valkey forge**

  `params.stemcell_os` and `params.stemcell_version` now flow into the valkey forge's service instance deployments, which valkey-forge 1.2.0 had hardcoded to jammy and `latest` in its plan templates.

- **The services CA is seeded on deploy**

  The post-deploy hook now seeds `blacksmith_services_ca` into CredHub when the TLS features need it, so provisioning a service no longer fails with a CredHub 404 until someone runs the `register` addon. The broker's server certificate also carries `params.fqdn` as a SAN, so gorouter can validate it for registered routes.

- **Release pins**

  The blacksmith release moves from 2.3.0 to 2.5.0, with the intermediate versions 2.3.1, 2.3.4 through 2.3.10, and 2.4.0 along the way. Among them, 2.3.1 renders `bosh.ca_cert` into the broker config, and 2.3.4 packages a broker whose director client trusts that CA, so an external director with a private CA can verify. The forge pins move valkey-forge from 1.2.0 to 1.4.0, redis-forge from 1.4.2 to 1.4.4, and rabbitmq-forge from 1.5.0 to 1.5.1. Valkey-forge 1.4.0 adds a `ca_certificate` field to TLS valkey bindings. The forge releases render the stemcell version as a quoted string from valkey-forge 1.3.1, redis-forge 1.4.3, and rabbitmq-forge 1.5.1 onward.

- **Pipeline removed**

  We removed the dormant Concourse pipeline and its `ci/` tree, which included the script that generated release notes.

### Fixes

- **External director CA parameter**

  The external-bosh overlay took the broker's CA from `params.external_bosh.address` when an explicit value was given, and it now takes the CA from `params.external_bosh.cacert`.

- **Valkey forge availability zones**

  The `valkey-service` network's subnets inherited an environment-namespaced zone, while the forge plans deploy into the bare `z1` zone, so service deploys failed with a zone mismatch. The subnets now use `z1`, and the cluster plan no longer asks for `z2`, which the network never defined.

- **Numeric stemcell pins in forge plans**

  A pin such as `1.460` was normalized to `1.46` when the broker re-merged a plan, so BOSH could not find the stemcell. The new forge pins quote the version themselves, and that fixes the problem.

- **Fix-secrets divergence on every redeploy**

  The kit declared a `blacksmith_services_ca` certificate variable that nothing used, and it collided with the CA the post-deploy hook seeds into CredHub. We dropped the variable, so a redeploy no longer trips the fix-secrets guard.

- **Register no longer breaks the next CF deploy**

  The `register` addon used to copy `nats_client_cert` into the CF deployment's CredHub namespace, and Genesis refused the next CF deploy of a vault-managed environment because the manifest secret also existed in CredHub. The addon no longer writes it.

- **Cloud config check**

  The check for the cloud config's compilation block looked it up by name in a list, but the block is a single mapping with no name, so the check now reads the block directly.

- **Smaller corrections**

  We removed an empty duplicate `releases` key from the blacksmith release manifest, which merge tools that reject duplicate keys refused outright. We also fixed the retry warning for the CA sync, which passed its call path with a redundant argument.
