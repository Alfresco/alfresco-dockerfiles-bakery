# Alfresco Dockerfiles Bakery 🍞

[![release](https://img.shields.io/github/v/release/Alfresco/alfresco-dockerfiles-bakery?display_name=release)](https://github.com/Alfresco/alfresco-dockerfiles-bakery/releases/latest)
[![CI](https://github.com/Alfresco/alfresco-dockerfiles-bakery/actions/workflows/build_and_test.yml/badge.svg)](https://github.com/Alfresco/alfresco-dockerfiles-bakery/actions/workflows/build_and_test.yml)
[![CI from forks](https://github.com/Alfresco/alfresco-dockerfiles-bakery/actions/workflows/build_forks.yml/badge.svg)](https://github.com/Alfresco/alfresco-dockerfiles-bakery/actions/workflows/build_forks.yml)

As outlined in the [Hyland Alfresco support
policy](https://docs.hyland.com/r/Alfresco/Alfresco-Content-Services/23.7/Alfresco-Content-Services/Install/Overview/Install-and-deploy-methods),
pre-built container images are intended as reference for creating your own
customized images, incorporating deployment guidelines, security best practices,
and any necessary custom extensions. While this policy remains unchanged, we are
supporting the community further by open-sourcing the Alfresco Dockerfiles
Bakery, a tool designed to simplify the deployment of the Alfresco platform and
assist you in building tailored container images, with the help of [Docker
Bake](https://docs.docker.com/build/bake/).

- [Alfresco Dockerfiles Bakery 🍞](#alfresco-dockerfiles-bakery-)
  - [Prerequisites](#prerequisites)
    - [Vagrant alternative](#vagrant-alternative)
    - [Artifact repository authentication](#artifact-repository-authentication)
  - [Getting started quickly](#getting-started-quickly)
  - [Customizing the images](#customizing-the-images)
    - [Customizing the Alfresco Content Repository image](#customizing-the-alfresco-content-repository-image)
    - [Customizing the Share image](#customizing-the-share-image)
    - [Customizing the Community Batch Indexing image](#customizing-the-community-batch-indexing-image)
  - [Supported Architectures](#supported-architectures)
    - [Targeting a specific architecture](#targeting-a-specific-architecture)
    - [Multi-arch images](#multi-arch-images)
  - [Building older versions](#building-older-versions)
  - [Testing locally](#testing-locally)
    - [Testing with helm](#testing-with-helm)
    - [Testing with docker compose](#testing-with-docker-compose)
  - [Security scanning](#security-scanning)
  - [Software Bill of Materials](#software-bill-of-materials)
  - [Build provenance](#build-provenance)
  - [Fetch artifacts script](#fetch-artifacts-script)
    - [Usage](#usage)
    - [Arguments](#arguments)
      - [Targets (optional)](#targets-optional)
      - [Options](#options)
    - [Examples](#examples)
    - [Environment Variables](#environment-variables)
  - [Known issues](#known-issues)
  - [Release](#release)

## Prerequisites

Building images requires the following tools:

- A recent enough Docker installation (with `buildx` support)
- Credentials to access the Alfresco artifacts (Cloudsmith and the Nexus
  archive), if building Enterprise images
- Some common unix tools: `jq`, `yq`, `make`
- Python 3 with pyyaml (`pip install pyyaml`) for fetching artifacts via the
  `fetch-artifacts.py` script

Alternatively, you can use the provided [Vagrantfile](Vagrantfile) to create a
dedicated VM with all the required tools installed. This is useful if you want
to build the images without installing the tools on your local machine.

### Vagrant alternative

Vagrant is the command line utility for managing the lifecycle of virtual machines.

To use the provided Vagrantfile, you need to have Vagrant and VirtualBox installed
on your machine. You can follow the instructions below to install them:

- Install [vagrant](https://developer.hashicorp.com/vagrant/install)
- Install [VirtualBox](https://www.virtualbox.org/wiki/Downloads)

Then run from the main folder of this project:

```sh
vagrant up
```

Vagrant will create an ubuntu 24.04 virtual machine in VirtualBox, fetch all the
required Bakery dependencies, and then you can enter the environment by running:

```sh
vagrant ssh
```

Then you can proceed running the `make` commands as described later in this
document.

### Artifact repository authentication

Alfresco artifacts are published to Cloudsmith (`artifacts.hyland.dev`).
Releases from November 2026 onward (ACS/APS 26.3+, including 23.x/25.x service
packs) are only available there; older versions are still fetched from the
read-only Nexus archive (`nexus.alfresco.com`). Each artifact declares which one
it comes from through its `source` (see [Sources](#sources)).

Community artifacts are available anonymously. Enterprise artifacts require
credentials, configured in the standard `~/.netrc` authentication file.

Using your preferred editor, create `~/.netrc` with the following contents:

```sh
machine artifacts.hyland.dev
login first-last
password my-cloudsmith-api-key

machine nexus.alfresco.com
login myuser
password mypassword
```

For Cloudsmith, the login is your Okta username (`first-last`) and the password
is your personal Cloudsmith API key; read access is granted through the
`cloudsmith-alfresco-read` Okta group.

Make sure to make the file non-world readable:

```sh
chmod 600 ~/.netrc
```

Credentials are resolved from your `~/.netrc` file by the host of each source, so
a `~/.netrc` may hold an entry for every host you fetch from. Sources whose host
has no matching entry are accessed anonymously. To point the build at your own
Maven repositories, see [Bring your own repository](docs/bring-your-own-repository.md).

## Getting started quickly

If you do not plan on applying specific customizations but just want to get
Alfresco images updated (e.g. with the latest OS security patches), you can
simply run the command below from the root of this project:

```sh
make enterprise
```

or for Community edition:

```sh
make community
```

This command will build locally all the docker images this project offers.

For more information on the available images, browse the top level folders,
excluding `artifacts_cache`, `scripts` and `test`.

For more information on the available targets, run:

```sh
make help
```

Below are some environment variables which can be used to customize the build
process:

- `REGISTRY`: The registry where the images will be pushed (authentication is
  ensured by the `make` wrapper)
- `REGISTRY_NAMESPACE`: The namespace where the images will be pushed (e.g.
  REGISTRY/REGISTRY_NAMESPACE/IMAGE_NAME:TAG)
- `TAG`: The tag to use for the images (default is `latest`)
- `TARGETARCH`: The architecture to build the images for (default is the
  architecture of the system where the build is run). See [Supported
  Architectures](#supported-architectures) for more information.
- `BAKE_NO_CACHE`: Set to `1` to disable the cache during the build process
- `BAKE_NO_SBOM`: Set to `1` to not attach an SBOM attestation to the images when
  pushing them to a registry. See [Software Bill of Materials](#software-bill-of-materials)
  for more information.
- `BAKE_PROVENANCE`: Provenance attestation to attach to the images when pushing
  them to a registry, disabled (`false`) by default. Set to `mode=min` or
  `mode=max` to describe your own build. See [Build
  provenance](#build-provenance) for more information.

For example, to build multi-arch images for ARM64 and X86_64 and push them to a
custom registry, you can run the following command:

```sh
export REGISTRY=myecr.domain.tld REGISTRY_NAMESPACE=myalfrescobuilds TARGETARCH=linux/amd64,linux/arm64
make all
```

## Customizing the images

All the images running a Java web application are built on the Alfresco base
Tomcat image. The servlet container they embed is configured with the `TOMCAT_*`
environment variables documented in [tomcat/README.md](tomcat/README.md).

The binaries and drop-in content of every image are named build contexts. The
[Build context reference](#build-context-reference) lists all of them in one
place.

### Customizing the Alfresco Content Repository image

The Alfresco Content Repository image can be customized by adding files into
specific folders:

- Alfresco Module Packages (AMPs) files in the [amps](repository/amps/README.md)
  folder for both Enterprise and Community editions
  - For Enterprise-only AMPs files in the
    [amps-enterprise](repository/amps_enterprise/README.md) folder
  - For Community-only AMPs files in the
    [amps-community](repository/amps_community/README.md) folder
- Simple Module (JAR) files in the
  [simple_modules](repository/simple_modules/README.md) folder
- Additional JAR files for the JRE in the [libs](repository/libs/README.md)
  folder

These sources use named Docker Bake build contexts with the folders above as
their defaults. Each source can be customized independently with `--set`:

```sh
docker buildx bake repository \
  --set repository.contexts.repo_libs=./custom-libs
```

Repository contexts are `repo_distribution`, `repo_amps`, `repo_amps_edition`,
`repo_libs`, and `repo_simple_modules`. The replacement directory is used as the
root of the corresponding build context. `repo_distribution` supplies the
Alfresco Content Services distribution zip, which lets a build source the
distribution from a local folder instead of the in-tree `repository/distribution`.

#### Overriding a build context source

Each of these inputs is a named Docker Bake build context, so you can supply it
from your own source instead of the in-tree default. Depending on how you supply
the files, there are two behaviours:

- **Merge with the fetched defaults** — add your files to the in-tree default
  folders (`repository/amps`, `repository/amps_<edition>`, `repository/libs`,
  `repository/simple_modules`). `fetch_artifacts.py` (run by `make`) fills those
  same folders with the Nexus defaults such as `share-services` and `aos`, so
  your files land **alongside** them and both end up in the image.
- **Replace a context wholesale** — point a context at a *different* source with
  `--set`. The replacement becomes the **root** of the context, so it must
  contain every file you want for that input; it does **not** merge with the
  in-tree folder, and any default it omits (e.g. `share-services`, `aos`) is
  dropped.

The table below lists each repository context, what you put in it, and where the
files land in the built image:

| Scenario | Context | Put in the folder | Lands in the image |
| --- | --- | --- | --- |
| Add / override an AMP module (both editions) | `repo_amps` | `*.amp` | installed into `alfresco.war` |
| Add / override an edition-only AMP | `repo_amps_edition` | `*.amp` (community/enterprise) | installed into `alfresco.war` |
| Add / override a Tomcat library | `repo_libs` | `*.jar` (e.g. JDBC drivers) | `/usr/local/tomcat/lib/` |
| Add / override a simple module | `repo_simple_modules` | `*.jar` | `/usr/local/tomcat/modules/platform/` |

For example, supply your own AMPs (the folder must hold every AMP the image
should have), Tomcat libraries and simple modules from local folders:

**Add or override AMPs** (both editions) — installed into `alfresco.war`:

```sh
docker buildx bake repository \
  --set repository.contexts.repo_amps=./my-amps
```

**Add or override an edition-only AMP** (`repository/amps_community` or
`repository/amps_enterprise`) — installed into `alfresco.war`:

```sh
docker buildx bake repository \
  --set repository.contexts.repo_amps_edition=./my-edition-amps
```

**Add or override a Tomcat library** (e.g. a JDBC driver) — placed in
`/usr/local/tomcat/lib/`:

```sh
docker buildx bake repository \
  --set repository.contexts.repo_libs=./my-libs
```

**Add or override a simple module** (platform JAR) — placed in
`/usr/local/tomcat/modules/platform/`:

```sh
docker buildx bake repository \
  --set repository.contexts.repo_simple_modules=./my-simple-modules
```

You can also combine them in a single build:

```sh
docker buildx bake repository \
  --set repository.contexts.repo_amps=./my-amps \
  --set repository.contexts.repo_libs=./my-libs \
  --set repository.contexts.repo_simple_modules=./my-simple-modules
```

A local folder is only one of the source types a Docker Bake named context
accepts. You can also point a context at a Git URL (optionally with a ref and
subdirectory), an HTTP tarball URL, or an image reference. For example, to pull
the AMPs from a Git repository at a given tag and subdirectory:

```sh
docker buildx bake repository \
  --set repository.contexts.repo_amps=https://github.com/myorg/my-amps.git#v1.0.0:amps
```

For the exact syntax of each source type, see the Docker Bake documentation on
[named contexts](https://docs.docker.com/build/bake/reference/#targetcontexts)
and [build contexts](https://docs.docker.com/build/building/context/).

### Customizing the Share image

The Share image can be customized by adding files into specific folders:

- Alfresco Module Packages (AMPs) files in the [amps](share/amps/README.md)
  folder
- Share Simple Module (JAR) files in the
  [simple_modules](share/simple_modules/README.md) folder

These sources use named Docker Bake build contexts with the folders above as
their defaults. Each source can be customized independently with `--set`:

```sh
docker buildx bake share \
  --set share.contexts.share_amps=./custom-share-amps
```

Share contexts are `share_distribution`, `share_amps`, and
`share_simple_modules`. The replacement directory is used as the root of the
corresponding build context. `share_distribution` supplies the Alfresco Share
distribution zip, which lets a build source the distribution from a local folder
instead of the in-tree `share/distribution`.

### Build context reference

Every image reads its downloaded artifacts and drop-in content through named
Docker Bake build contexts. This table lists all of them in one place, for every
image. Repository and Share are described in detail in their own sections above.

To replace a context, use `--set <target>.contexts.<context>=<source>`. The
replacement becomes the root of that context, so it must contain every file you
want for that input. The source can be a local folder, a Git URL, an HTTP
tarball URL or an image reference, as described in
[Overriding a build context source](#overriding-a-build-context-source). The
defaults point at the folders in this repository, so a build without `--set`
behaves as before.

| Bake target | Context | What it holds | Default folder |
|---|---|---|---|
| `repository_community`, `repository_enterprise` | `repo_distribution` | ACS distribution zip | `repository/distribution` |
| `repository_community`, `repository_enterprise` | `repo_amps` | AMPs for both editions | `repository/amps` |
| `repository_community`, `repository_enterprise` | `repo_amps_edition` | Edition-only AMPs | `repository/amps_community` or `repository/amps_enterprise` |
| `repository_community`, `repository_enterprise` | `repo_libs` | Extra Tomcat libraries | `repository/libs` |
| `repository_community`, `repository_enterprise` | `repo_simple_modules` | Simple module JARs | `repository/simple_modules` |
| `share_community`, `share_enterprise` | `share_distribution` | Share distribution zip | `share/distribution` |
| `share_community`, `share_enterprise` | `share_amps` | Share AMPs | `share/amps` |
| `share_community`, `share_enterprise` | `share_simple_modules` | Share simple module JARs | `share/simple_modules` |
| `acc` | `acc_distribution` | Control Center distribution zip | `adf-apps/acc` |
| `adw` | `adw_distribution` | Digital Workspace distribution zip | `adf-apps/adw` |
| `aps-admin` | `aps_admin_distribution` | Admin application WAR | `aps/admin/distribution` |
| `aps-admin` | `aps_admin_libs` | Extra Tomcat libraries | `aps/admin/libs` |
| `aps-admin` | `aps_admin_configs` | Property templates | `aps/admin/configs` |
| `aps-app` | `aps_app_distribution` | Process Services application WAR | `aps/app/distribution` |
| `aps-app` | `aps_app_libs` | Extra Tomcat libraries | `aps/app/libs` |
| `aps-app` | `aps_app_configs` | Property templates | `aps/app/configs` |
| `ats_sfs` | `ats_sfs_distribution` | Shared File Store JAR | `ats/sfs` |
| `ats_trouter` | `ats_trouter_distribution` | Transform Router JAR | `ats/trouter` |
| `audit_storage` | `audit_storage_distribution` | Audit Storage JAR | `audit-storage` |
| `cic_connector_bulk_ingester` | `cic_connector_bulk_ingester_distribution` | Bulk Ingester JAR | `cic-connector/cic-connector-bulk-ingester` |
| `cic_connector_live_ingester` | `cic_connector_live_ingester_distribution` | Live Ingester JAR | `cic-connector/cic-connector-live-ingester` |
| `cic_connector_nucleus_sync` | `cic_connector_nucleus_sync_distribution` | Nucleus Sync JAR | `cic-connector/cic-connector-nucleus-sync` |
| `connector_ms365` | `connector_ms365_distribution` | Microsoft 365 connector JAR | `connector/ms365` |
| `connector_msteams` | `connector_msteams_distribution` | Microsoft Teams connector JAR | `connector/msteams` |
| `search_batch_indexing` | `search_batch_indexing_distribution` | Batch Indexing JAR | `search/community` |
| `alfresco-elasticsearch-live-indexing-mediation`, `alfresco-elasticsearch-live-indexing-metadata`, `alfresco-elasticsearch-live-indexing-path`, `alfresco-elasticsearch-live-indexing-content` | `search_liveindexing_distribution` | Live Indexing JAR | `search/enterprise/common` |
| `alfresco-elasticsearch-live-indexing` | `search_liveindexing_distribution` | All-in-one Live Indexing JAR | `search/enterprise/all-in-one` |
| `search_reindexing` | `search_reindexing_distribution` | Reindexing JAR | `search/enterprise/reindexing` |
| `search_service` | `search_service_distribution` | Search Services (Solr) distribution zip | `search/service/distribution` |
| `sync` | `sync_distribution` | Sync Service distribution zip | `sync/distribution` |
| `sync` | `sync_connectors` | Connector configuration files, copied to `connectors/` in the service folder | `sync/configs/connectors` |
| `tengine_aio` | `tengine_aio_distribution` | All-in-one Transform Core JAR | `tengine/aio` |
| `tengine_aio` | `tengine_aio_imagemagick` | ImageMagick RPMs | `tengine/imagemagick` |
| `tengine_aio` | `tengine_aio_libreoffice` | LibreOffice distribution archive | `tengine/libreoffice` |
| `tengine_aio` | `tengine_aio_pdfrenderer` | PDF Renderer archive | `tengine/pdfrenderer` |
| `tengine_imagemagick` | `tengine_imagemagick_distribution` | Transform JAR and ImageMagick RPMs | `tengine/imagemagick` |
| `tengine_libreoffice` | `tengine_libreoffice_distribution` | Transform JAR and LibreOffice distribution archive | `tengine/libreoffice` |
| `tengine_misc` | `tengine_misc_distribution` | Transform JAR | `tengine/misc` |
| `tengine_pdfrenderer` | `tengine_pdfrenderer_distribution` | Transform JAR and PDF Renderer archive | `tengine/pdfrenderer` |
| `tengine_tika` | `tengine_tika_distribution` | Transform JAR | `tengine/tika` |

For example, build the Audit Storage image with a locally supplied artifact
folder:

```sh
docker buildx bake audit_storage \
  --set audit_storage.contexts.audit_storage_distribution=./custom-audit-storage
```

Files owned by the Bakery, such as each image's `entrypoint.sh`, always come from
the image's main context and are not part of these contexts.

### Customizing the Community Batch Indexing image

The Community Batch Indexing image (`search_batch_indexing`) packages the
Alfresco Elasticsearch community connector for Elasticsearch-based Community
Edition deployments. Batch indexing is currently available for ACS 26.

Set `ACS_VERSION` to select the ACS version when building directly. For example,
build the batch indexing image for ACS 26:

```sh
ACS_VERSION=26 docker buildx bake search_batch_indexing
```

To build all Community Edition images for a selected ACS version, use:

```sh
make community ACS_VERSION=26
```

For ACS 23 and ACS 25, the `community` group builds the Solr-based Search
Service instead of batch indexing.

Runtime behaviour can be controlled via environment variables passed to the
container and via standard Spring externalized configuration (e.g. mounted config
files). See [search/community/README.md](search/community/README.md) for the full list of supported variables and customization options.

## Supported Architectures

Depending on the environment where you plan to run the docker images you build,
it is possible to build Alfresco images the following architectures:

- X86_64 (linux/amd64): Regular intel processor based systems
- ARM64 (linux/arm64): ARM processor based systems (e.g. Apple Silicon or AWS
  Graviton)

By default, the images are built for the architecture of the system where the
build is run.

### Targeting a specific architecture

To build images for a specific architecture, you can set the `TARGETARCH`
environment variable to the desired architecture.
For example, to build all Alfresco images for ARM64, you can run the following
command:

```sh
export TARGETARCH=linux/arm64
make all
```

To build just a specific image use you'll need to use `docker buildx bake`
directly, but the `TARGETARCH` environment variable also works:

```sh
export TARGETARCH=linux/arm64
docker buildx bake tengine_imagemagick
```

### Multi-arch images

Images can be built with multi-arch support. This is done by using the
same environment variable as above, and passing target architectures as a
comma-separated list.
By doing so, you're not solely build an image and its manifest, but a list of
manifests for each target architecture. That makes it possible to reference the
same image name and tag, and have the right image pulled for the right
architecture.

```sh
export TARGETARCH=linux/amd64,linux/arm64
make all
```

It's important to note that building multi-arch images requires the use of
Docker BuildKit, which is enabled by default in Docker 20.10 and later and
also requires images to be pushed to a registry that supports multi-arch.

:warning: Multi-arch build cannot be loaded into the local docker image cache.
This is due to a limitation of the `docker` exporter in BuildKit.
In order to produce multi-arch images one needs to:

- Set the REGISTRY environment variable to the target registry
- Set the REGISTRY_NAMESPACE environment variable to the target namespace

The `make` wrapper would handle the authentication part for you:

```sh
export REGISTRY=myecr.domain.tld REGISTRY_NAMESPACE=myalfrescobuilds TARGETARCH=linux/amd64,linux/arm64
make repository
```

You can also run bake directly but you need to be sure to have done the
authentication before running the `docker buildx bake` command with an
additional argument to tell the tool to push the images to the registry:

```sh
export REGISTRY=myecr.domain.tld REGISTRY_NAMESPACE=myalfrescobuilds TARGETARCH=linux/amd64,linux/arm64
docker buildx bake repository --set *.output=type=registry,push=true
```

## Building specific ACS versions

Versions of artifacts being downloaded specific to the ACS version are defined
in `artifacts-XX.yaml` files for each component.

To build a specific ACS version, pass the `ACS_VERSION` env to either `make`
or `docker buildx bake`.

- ACS 26 (current default) - `ACS_VERSION=26` - Will use `artifacts-26.yaml` files
- ACS 25  - `ACS_VERSION=25` - Will use `artifacts-25.yaml` files
- ACS 23  - `ACS_VERSION=23` - Will use `artifacts-23.yaml` files

```sh
make enterprise ACS_VERSION=23
```

```sh
ACS_VERSION=23 docker buildx bake enterprise
```

Tomcat values are selected automatically from `docker-bake.hcl` based on
`ACS_VERSION`.

If needed, you can still override Tomcat values explicitly using `--set`.

Before switching build to other version clean the artifacts using `make clean`
then fetch correct version with e.g.:

```sh
make clean prepare ACS_VERSION=23
```

Superseded versions of an artifact are also pruned automatically from its
target folder as soon as the new version is fetched, so re-running with a
different `ACS_VERSION` (or after bumping a version in an `artifacts-XX.yaml`
file) without `make clean` first will not leave stale files behind.

Artifacts set in the artifacts file are fetched from their source Maven repository and
their checksum is verified, provided the artifact has a checksum value which is
a concatenation of the algorithm and optionally the checksum in the format
`<algorithm>:<checksum>`. If the checksum is not provided, the script will
try to fetch it from the source repository reusing the computed artifact url and
appending the `.algorithm` extension to it.

## Testing locally

Once the images are built, you can test them locally using either Helm or Docker Compose.

### Testing with helm

Follow the general instructions for [installing Alfresco on
KinD](https://alfresco.github.io/acs-deployment/docs/helm/kind-deployment.html)
until the point where you have to run `helm install`.

If the images has not been pushed to a remote repository, you can easily load
all the locally built images in the local KinD cluster with:

```sh
kind load docker-image $(docker images --format "{{.Repository}}" | grep "^localhost/alfresco" | xargs)
```

Before running the `helm install` command, you need adjust the registry and
image namespace references in the provided
[test-overrides.yaml](test/helm/test-overrides.yaml) file:

```sh
REGISTRY=localhost REGISTRY_NAMESPACE=alfresco TAG=latest
sed -i "s|localhost/alfresco/|${REGISTRY}/${REGISTRY_NAMESPACE}/|g" test/helm/test-overrides.yaml
sed -i "s|tag: latest|tag: ${TAG}|g" test/helm/test-overrides.yaml
```

If you are testing the community edition, you also need to adjust the image
references for the Share and Repository images:

```sh
sed -i "s|/alfresco-content-repository|/alfresco-content-repository-community|g" test/helm/test-overrides.yaml
sed -i "s|/alfresco-share|/alfresco-share-community|g" test/helm/test-overrides.yaml
```

Then you can finally run `helm install` passing as values the provided files.

For enterprise edition:

```sh
helm install acs alfresco/alfresco-content-services \
  --values=test/helm/enterprise-integration-test-values.yaml \
  --values=test/helm/test-overrides.yaml \
  --values=test/helm/test-overrides-enterprise.yaml \
  --atomic \
  --timeout 10m0s \
  --namespace alfresco
```

For community edition:

```sh
helm install acs alfresco/alfresco-content-services \
  --values=test/helm/community_values.yaml \
  --values=test/helm/community-integration-test-values.yaml \
  --values=test/helm/test-overrides.yaml \
  --values=test/helm/test-overrides-community.yaml \
  --set global.search.sharedSecret=$(openssl rand -hex 24) \
  --atomic \
  --timeout 10m0s \
  --namespace=alfresco
```

### Testing with docker compose

You can use Docker Compose to test the built images locally as follows:

1. Fetch upstream compose definitions from acs-deployment repository:

   ```sh
   git clone https://github.com/Alfresco/acs-deployment.git
   ```

2. Copy the compose files from the acs-deployment repository to the test folder
   of this repository:

   ```sh
   cp -r acs-deployment/docker-compose/* test/
   ```

3. Run compose together with one of the available override files, which allow
   you to easily reference built images using
   `$REGISTRY/$REGISTRY_NAMESPACE/component-name:$TAG` format:

   ```sh
   export REGISTRY=localhost REGISTRY_NAMESPACE=alfresco TAG=latest
   docker compose -f test/compose.yaml -f test/enterprise-override.yaml up -d
   ```

   For community edition instead:

    ```sh
    export REGISTRY=localhost REGISTRY_NAMESPACE=alfresco TAG=latest
    docker compose -f test/community-compose.yaml -f test/community-override.yaml up -d
    ```

## Security scanning

The images built by this project may be scanned for vulnerabilities using Grype,
if the `grype` binary is available in the PATH.

> Grype is an open-source scanner for container images, ideal for identifying
> recent vulnerabilities, especially within base OS images. While it supports
> application libraries, it lacks reachability analysis, meaning it cannot
> confirm whether vulnerabilities are actually exploitable in the context of the
> application. For accurate insights, refer to Alfresco Security bulletins and
> contact Hyland support, as these sources provide vetted information after
> manual triaging of scanner findings within the application code. Remember to
> always assess findings within the context of your specific deployment.

Images built from `java_base` use
`docker.io/rockylinux/rockylinux:9-minimal`, set through the
`IMAGE_BASE_LOCATION` bake variable. [`.grype.yaml`](.grype.yaml) skips
`java-archive` packages, so application JARs are left out. Recorded results are
in [docs/security-scanning.md](docs/security-scanning.md).

If you want to run the security scan manually, you can use the following command:

```sh
make grype GRYPE_TARGET=repository GRYPE_OPTS="-f high --only-fixed --ignore-states wont-fix"
```

`GRYPE_TARGET` accepts any `docker-bake.hcl` target or group name (e.g. `repository`,
`share`, `community`, `enterprise`).

You can pass `GRYPE_OPTS` to override the default options passed to Grype, which
by default exit with a non-zero status if any vulnerability greater than high is
found and is filtering out known issues for which a fix is not available (yet or
ever).

Set `GRYPE_OUTPUT_DIR` to write each image's scan output to a file in that directory
instead of printing it to stdout, and `GRYPE_OUTPUT_FORMAT` to pick the format (see
Grype's `-o`/`--output` flag), e.g. to collect SARIF reports for upload elsewhere:

```sh
make grype GRYPE_TARGET=repository GRYPE_OPTS="--only-fixed --ignore-states wont-fix" GRYPE_OUTPUT_DIR=sarif GRYPE_OUTPUT_FORMAT=sarif
```

You can also run grype automatically at the end of the build process by setting
`GRYPE_ONBUILD`:

```sh
make all GRYPE_ONBUILD=1
```

## Software Bill of Materials

Images pushed to a registry carry an SPDX Software Bill of Materials, attached
as a [BuildKit SBOM
attestation](https://docs.docker.com/build/metadata/attestations/sbom/), with
one attestation per image and per platform.

Getting an SBOM requires `REGISTRY` to be set, since the `docker` exporter used
when loading images locally cannot carry attestations:

```sh
export REGISTRY=myecr.domain.tld REGISTRY_NAMESPACE=myalfrescobuilds
make repository
```

When calling bake directly instead of going through the `make` wrapper, pass
`--sbom=true` yourself:

```sh
docker buildx bake repository --set *.output=type=registry,push=true --sbom=true
```

Set `BAKE_NO_SBOM=1` to turn SBOM generation off, for instance when targeting a
registry which does not support OCI attestation manifests.

To retrieve the SBOM of an image (the registry below is a placeholder, use your
own):

```sh
docker buildx imagetools inspect myecr.domain.tld/myalfrescobuilds/alfresco-content-repository:<tag> --format '{{ json .SBOM }}'
```

For a multi-arch image the output is keyed by platform, so pick one to get a
plain SPDX document:

```sh
docker buildx imagetools inspect myecr.domain.tld/myalfrescobuilds/alfresco-content-repository:<tag> --format '{{ json (index .SBOM "linux/amd64").SPDX }}'
```

The resulting document can be fed to any SPDX-aware tooling, for example to scan
it without pulling the image:

```sh
docker buildx imagetools inspect myecr.domain.tld/myalfrescobuilds/alfresco-content-repository:<tag> --format '{{ json (index .SBOM "linux/amd64").SPDX }}' > sbom.spdx.json
grype sbom:sbom.spdx.json
```

## Build provenance

Provenance records how and where an image was built: the repository and commit
it was built from, the job which built it and the build parameters used. It is
attached to images pushed to a registry as a [BuildKit provenance
attestation](https://docs.docker.com/build/metadata/attestations/slsa-provenance/),
one attestation per image and per platform. This repository's CI builds attach
it in `mode=max`.

Provenance is disabled by default, since a record only describes the build which
produced it, and says nothing to whoever consumes the image unless they know the
build environment it points at. If you build your own images and want
provenance, describe your own build by setting `BAKE_PROVENANCE`:

```sh
export REGISTRY=myecr.domain.tld REGISTRY_NAMESPACE=myalfrescobuilds BAKE_PROVENANCE=mode=max
make repository
```

As with the SBOM, this requires `REGISTRY` to be set, since the `docker`
exporter used when loading images locally cannot carry attestations. When
calling bake directly instead of going through the `make` wrapper, pass
`--provenance` yourself:

```sh
docker buildx bake repository --set *.output=type=registry,push=true --provenance=mode=max
```

Use `mode=min` for the invocation details only, or leave provenance disabled
when targeting a registry which does not support OCI attestation manifests.

To retrieve the provenance of an image, picking one platform out of the
per-platform map (the registry below is a placeholder, use your own):

```sh
docker buildx imagetools inspect myecr.domain.tld/myalfrescobuilds/alfresco-content-repository:<tag> --format '{{ json (index .Provenance "linux/amd64").SLSA }}'
```

The interesting fields of the resulting [SLSA
v1](https://slsa.dev/spec/v1.0/provenance) statement are
`runDetails.builder.id`, which points at the CI job which produced the image,
and the `vcs:source` / `vcs:revision` build request arguments, which hold the
repository and the commit it was built from. The `mode=max` statement also
carries every build argument, the Dockerfile itself and the resolved base image
digests. To check which repository, commit and job an image comes from:

```sh
docker buildx imagetools inspect myecr.domain.tld/myalfrescobuilds/alfresco-content-repository:<tag> \
  --format '{{ json (index .Provenance "linux/amd64").SLSA }}' \
  | jq '{builder: .runDetails.builder.id,
         source: .buildDefinition.externalParameters.request.root.request.args["vcs:source"],
         revision: .buildDefinition.externalParameters.request.root.request.args["vcs:revision"]}'
```

## Fetch artifacts script

A Python script to download artifacts from Maven repositories (Cloudsmith, Nexus) based
on YAML configuration files.

> We recommend using `make` for local operations on this repository but if you
> want to only leverage the fetching script here is the explanation

### Usage

```bash
python3 scripts/fetch_artifacts.py [targets...] [options]
```

### Arguments

#### Targets (optional)

You can specify one or more targets:

- **No arguments**: Processes the entire repository (only files matching
  `artifacts-*.yaml`)
- **Directory path**: Searches for artifact files in the specified directory
  (only files matching `artifacts-*.yaml` in that directory)
- **File path**: Processes a specific artifact YAML file
- **Glob pattern**: Uses wildcards to match multiple files/directories

#### Options

- `--log-level {DEBUG,INFO,WARNING,ERROR}` - Set logging verbosity (default: INFO)
- `--log-file FILE` - Write logs to a file (in addition to console output)

### Examples

```bash
python3 scripts/fetch_artifacts.py
python3 scripts/fetch_artifacts.py repository
python3 scripts/fetch_artifacts.py repository share aps
python3 scripts/fetch_artifacts.py "**/artifacts-26.yaml"
python3 scripts/fetch_artifacts.py repository --log-level DEBUG
python3 scripts/fetch_artifacts.py repository --log-file download.log
```

### Sources

Each artifact in an `artifacts-*.yaml` file declares a `source` that must be
defined in [`sources.yaml`](sources.yaml) at the root of this repository. A
source is the root URL of a Maven repository; artifacts are fetched from it
using the standard Maven GAV layout. Credentials are never stored in
`sources.yaml`: they are resolved from your `~/.netrc` file by host, and anonymous
access is used when nothing matches. In CI the `~/.netrc` is written by the
[`setup-artifact-auth`](.github/actions/setup-artifact-auth/action.yml) action,
using the Nexus read-only secrets and a short-lived Cloudsmith token obtained
through GitHub OIDC.

To fetch Alfresco artifacts from your own Maven repositories instead of Nexus,
see [Bring your own repository](docs/bring-your-own-repository.md).

### Environment Variables

- `ACS_VERSION` - Alfresco Content Services version (default: "26")
- `SOURCES_FILE` - Path to the sources definition file (default: `sources.yaml`)

For authentication check out [artifact repository authentication](#artifact-repository-authentication)

## Known issues

- When building `all` target with `make`, which is meant to build only `acs`, the
  fetching script will also try to download the artifacts related to `aps`.
  Build will proceed as it will use the `default` bake target which points to
  `enterprise` and `community` targets.

## Release

- Check if acs and aps charts need to be updated in
  `.github/actions/acs-deployment` and `.github/actions/aps-deployment`  
  respectively.
- Ensure that the
  [supported-matrix](https://github.com/Alfresco/alfresco-updatecli/blob/master/deployments/values/supported-matrix.yaml)
  reflects the status of the currently released Alfresco products and update if
  necessary before proceeding.
- Ensure that in every `artifacts-*.yaml` file for both `repository` and
  `share` images, the `updatecli_amps_release_branch` key refer the latest minor
  version for every major acs version by inspecting the currently available
  release branches in [acs-packaging](https://github.com/Alfresco/acs-packaging)
  repository.
- Run the [updatecli
  workflow](https://github.com/Alfresco/alfresco-dockerfiles-bakery/actions/workflows/bumpVersions.yml)
  and review the changes.
- Merge all the eventual dependabot and updatecli PRs (for nginx and tomcat base
  images)
- Agree on a name for the release and make sure to add it to the release notes.

Once everything has been merged to master, you can proceed to create a release with:

```sh
gh release create v0.2.0 -t "🍞 Fougasse v0.2.0" --generate-notes -d
```

Finally review the autogenerated release notes, remove not so interesting
changes (e.g. GHA tuning and dependabot), highlight most interesting ones for
the end users and publish the release.
