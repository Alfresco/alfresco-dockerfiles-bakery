group "default" {
  targets = ["enterprise", "community"]
}

group "enterprise" {
  targets = [
    "content_service_enterprise",
    "search_enterprise",
    "ats",
    "tengines",
    "connectors",
    "adf_apps",
    "sync",
    "cic_connector"
  ]
}

function "select_community_search" {
  params = [acs_version]

  # Batch indexing (Elasticsearch) is only supported from ACS 26.2 onward.
  # ACS 23, 25, 26.0 and 26.1 use SOLR via search_service.
  # - regex() raises an error if there's no match
  # - can(expr) converts that error into false
  result = (
    can(regex("^(23|25|26\\.0|26\\.1)", acs_version)) ? "search_service" :
    "search_batch_indexing"
  )
}

group "community" {
  targets = ["content_service_community", select_community_search(ACS_VERSION), "tengines", "acc"]
}

group "content_service_enterprise" {
  targets = [
    "repository_enterprise",
    "share_enterprise",
    "audit_storage"
  ]
}

group "content_service_community" {
  targets = ["repository_community", "share_community"]
}

group "search_enterprise" {
  targets = ["search_liveindexing", "search_reindexing"]
}

group "ats" {
  targets = ["ats_trouter", "ats_sfs"]
}

group "tengines" {
  targets = ["tengine_libreoffice", "tengine_imagemagick", "tengine_tika", "tengine_pdfrenderer", "tengine_misc", "tengine_aio"]
}

group "connectors" {
  targets = ["connector_msteams", "connector_ms365"]
}

group "adf_apps" {
  targets = ["acc", "adw"]
}

group "aps" {
  targets = ["aps-admin", "aps-app"]
}

group "cic_connector" {
  targets = [
    "cic_connector_bulk_ingester",
    "cic_connector_live_ingester",
    "cic_connector_nucleus_sync"
  ]
}

variable "REGISTRY" {
  default = "localhost"
}

variable "REGISTRY_NAMESPACE" {
  default = "alfresco"
}

variable "TARGETARCH" {
  default = ""
}

variable "TAG" {
  default = ""
}

variable "ARTIFACT_VERSIONS" {
  default = "{}"
}

function "image_tag" {
  params = [artifact]
  result = TAG != "" ? TAG : lookup(jsondecode(ARTIFACT_VERSIONS), artifact, "latest")
}

# Build context folder of the targets that also expose it as a named context,
# so each folder is written once.
variable "CONTEXT_DIRS" {
  default = {
    search_reindexing = "./search/enterprise/reindexing"
    ats_trouter = "./ats/trouter"
    ats_sfs = "./ats/sfs"
    tengine_imagemagick = "./tengine/imagemagick"
    tengine_libreoffice = "./tengine/libreoffice"
    tengine_misc = "./tengine/misc"
    tengine_tika = "./tengine/tika"
    tengine_pdfrenderer = "./tengine/pdfrenderer"
    connector_msteams = "./connector/msteams"
    connector_ms365 = "./connector/ms365"
    search_batch_indexing = "./search/community"
    acc = "./adf-apps/acc"
    adw = "./adf-apps/adw"
    audit_storage = "./audit-storage"
    cic_connector_bulk_ingester = "./cic-connector/cic-connector-bulk-ingester"
    cic_connector_live_ingester = "./cic-connector/cic-connector-live-ingester"
    cic_connector_nucleus_sync = "./cic-connector/cic-connector-nucleus-sync"
  }
}

variable "LABEL_VENDOR" {
  default = "Hyland Software, Inc."
}

variable "LABEL_AUTHOR" {
  default = "Alfresco OPS-Readiness"
}

variable "LABEL_SOURCE" {
  default = "https://github.com/Alfresco/alfresco-dockerfiles-bakery"
}

variable "LABEL_GIT_SOURCE" {
  default = "${LABEL_SOURCE}.git"
}

variable "PRODUCT_LINE" {
  default = "Alfresco"
}

variable "CREATED" {
  default = formatdate("YYYY'-'MM'-'DD'T'hh':'mm':'ss'Z'", timestamp())
}

variable "GITHUB_SHA" {
  default = "deadbeef"
}

variable "REVISION" {
  default = "${GITHUB_SHA}"
}

variable "DISTRIB_NAME" {
  default = "rockylinux"
}

variable "DISTRIB_MAJOR" {
  default = "9"
}

variable "JDIST" {
  default = "jre"
}

variable "IMAGE_BASE_LOCATION" {
  default = "docker.io/rockylinux/rockylinux:9-minimal"
}

variable "LIVEINDEXING" {
  default = "metadata"
}

variable "ALFRESCO_GROUP_ID" {
  default = "1000"
}

variable "ALFRESCO_GROUP_NAME" {
  default = "alfresco"
}

variable "ACS_VERSION" {}

function "select_java_version" {
  params = [acs_version]

  # Map ACS versions to the desired Java major.
  # - regex() raises an error if there's no match
  # - can(expr) converts that error into false
  result = (
    can(regex("^(23|25)", acs_version)) ? "17" :
    "21"
  )
}

variable "JAVA_MAJOR" {
  default = select_java_version(ACS_VERSION)
}

variable "TOMCAT_VERSIONS" {
  default = {
    tomcat10 = {
      major   = 10
      version = "10.1.63"
      sha512  = "389f995f6b4abd81a5862b11ab3f239dcd22a158cd62ef97020aed6b1d6780a286f451a75db955d75495185217151373234970ddaf0de91ab3ed29cb0ded3ec3"
    }

    tomcat11 = {
      major   = 11
      version = "11.0.30"
      sha512  = "52d494ecbae8359a086cca3cf5c378ca1fbecd226d1faa15df9d6c43947edbdaf392e56526ab14806628f97b014063f3849f11de6df61727c1a359eb5f2feec3"
    }
  }
}

function "select_tomcat_field" {
  params = [acs_version]

  # Decide the tomcat* key based on the ACS version prefix.
  # - Use can(regex(...)) because regex() errors on no match.
  result = (
    can(regex("^(23|25)", acs_version)) ? "tomcat10" :
    "tomcat11"
  )
}

variable "TOMCAT_FIELD" {
  default = select_tomcat_field(ACS_VERSION)
}

target "java_base" {
  context = "./java"
  dockerfile = "Dockerfile"
  args = {
    DISTRIB_NAME = "${DISTRIB_NAME}"
    DISTRIB_MAJOR = "${DISTRIB_MAJOR}"
    JDIST = "${JDIST}"
    IMAGE_BASE_LOCATION = "${IMAGE_BASE_LOCATION}"
    JAVA_MAJOR = "${JAVA_MAJOR}"
  }
  labels = {
    "org.label-schema.schema-version" = "1.0"
    "org.label-schema.name" = "${PRODUCT_LINE} Java"
    "org.label-schema.vendor" = "${LABEL_VENDOR}"
    "org.label-schema.build-date" = "${CREATED}"
    "org.label-schema.url" = "${LABEL_SOURCE}"
    "org.label-schema.vcs-url" = "${LABEL_GIT_SOURCE}"
    "org.label-schema.vcs-ref" = "${REVISION}"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Java"
    "org.opencontainers.image.description" = "A base image shipping OpenJDK JRE ${JAVA_MAJOR} for Alfresco Products"
    "org.opencontainers.image.vendor" = "${LABEL_VENDOR}"
    "org.opencontainers.image.created" = "${CREATED}"
    "org.opencontainers.image.revision" = "${REVISION}"
    "org.opencontainers.image.url" = "${LABEL_SOURCE}"
    "org.opencontainers.image.source" = "${LABEL_GIT_SOURCE}"
    "org.opencontainers.image.authors" = "${LABEL_AUTHOR}"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-base-java:${JDIST}${JAVA_MAJOR}-${DISTRIB_NAME}${DISTRIB_MAJOR}"]
  output = ["type=cacheonly"]
  platforms = split(",", "${TARGETARCH}")
}

# Tomcat variables are set by makefile using tomcat/tomcat_versions.yaml
variable "TOMCAT_MAJOR" {
  default = TOMCAT_VERSIONS[TOMCAT_FIELD].major
}
variable "TOMCAT_VERSION" {
  default = TOMCAT_VERSIONS[TOMCAT_FIELD].version
}
variable "TOMCAT_SHA512" {
  default = TOMCAT_VERSIONS[TOMCAT_FIELD].sha512
}

variable "TCNATIVE_VERSION" {
  default = "2.0.16"
}

variable "TCNATIVE_SHA512" {
  default = "a38713bfd18a0e6cab9cfb8cacb694fecb6790c13ff495a56ca804f8c9fe2e521356e4eeeef1e2c9967a5f36618779dc321adf65a069676290cf493d6222fbb9"
}

target "tomcat_base" {
  context = "./tomcat"
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
  }
  args = {
    TOMCAT_MAJOR = "${TOMCAT_MAJOR}"
    TOMCAT_VERSION = "${TOMCAT_VERSION}"
    TOMCAT_SHA512 = "${TOMCAT_SHA512}"
    TCNATIVE_VERSION = "${TCNATIVE_VERSION}"
    TCNATIVE_SHA512 = "${TCNATIVE_SHA512}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Tomcat"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Tomcat"
    "org.opencontainers.image.description" = "A base image shipping Tomcat for Alfresco Products"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-base-tomcat:tomcat${TOMCAT_MAJOR}-${JDIST}${JAVA_MAJOR}-${DISTRIB_NAME}${DISTRIB_MAJOR}"]
  output = ["type=cacheonly"]
}

variable "ALFRESCO_REPO_USER_ID" {
  default = "33000"
}

variable "ALFRESCO_REPO_USER_NAME" {
  default = "alfresco"
}

target "repository" {
  context = "./repository"
  dockerfile = "Dockerfile"
  inherits = ["tomcat_base"]
  contexts = {
    tomcat_base = "target:tomcat_base"
    repo_distribution = "./repository/distribution"
    repo_amps = "./repository/amps"
    repo_amps_edition = "./repository/amps_${repository_editions.name}"
    repo_libs = "./repository/libs"
    repo_simple_modules = "./repository/simple_modules"
  }
  args = {
    ALFRESCO_REPO_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_REPO_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_REPO_USER_ID = "${ALFRESCO_REPO_USER_ID}"
    ALFRESCO_REPO_USER_NAME = "${ALFRESCO_REPO_USER_NAME}"
    ALFRESCO_REPO_ARTIFACT = "${repository_editions.artifact}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Content Repository (${repository_editions.name})"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Content Repository (${repository_editions.name})"
    "org.opencontainers.image.description" = "Alfresco Content Services Repository ${repository_editions.name} edition"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/${repository_editions.image_name}:${image_tag(repository_editions.artifact)}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")

  name = "repository_${repository_editions.name}"

  matrix = {
    repository_editions = [
      {
        artifact = "alfresco-content-services-community-distribution",
        image_name = "alfresco-content-repository-community",
        name = "community"
      },
      {
        artifact = "alfresco-content-services-distribution",
        image_name = "alfresco-content-repository",
        name = "enterprise"
      }
    ]
  }
}

variable "ALFRESCO_LIVEINDEX_USER_ID" {
  default = "33011"
}

variable "ALFRESCO_LIVEINDEX_USER_NAME" {
  default = "liveindexer"
}

target "search_liveindexing" {
  matrix = {
    liveindexing = [
      {
        artifact = "alfresco-elasticsearch-live-indexing-mediation",
        name = "mediation",
        context = "./search/enterprise/common"
      },
      {
        artifact = "alfresco-elasticsearch-live-indexing-metadata",
        name = "metadata",
        context = "./search/enterprise/common"
      },
      {
        artifact = "alfresco-elasticsearch-live-indexing-path",
        name = "path",
        context = "./search/enterprise/common"
      },
      {
        artifact = "alfresco-elasticsearch-live-indexing-content",
        name = "content",
        context = "./search/enterprise/common"
      },
      {
        artifact = "alfresco-elasticsearch-live-indexing",
        name = "all-in-one",
        context = "./search/enterprise/all-in-one"
      }
    ]
  }
  name = "${liveindexing.artifact}"
  args = {
    LIVEINDEXING = "${liveindexing.artifact}"
    ALFRESCO_LIVEINDEX_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_LIVEINDEX_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_LIVEINDEX_USER_ID = "${ALFRESCO_LIVEINDEX_USER_ID}"
    ALFRESCO_LIVEINDEX_USER_NAME = "${ALFRESCO_LIVEINDEX_USER_NAME}"
  }
  context = liveindexing.context
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    search_liveindexing_distribution = liveindexing.context
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Enterprise Search - ${liveindexing.name}"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Enterprise Search - ${liveindexing.name}"
    "org.opencontainers.image.description" = "${PRODUCT_LINE} Enterprise Search - ${liveindexing.name} live indexing"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/${liveindexing.artifact}:${image_tag(liveindexing.artifact)}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_REINDEX_USER_ID" {
  default = "33011"
}

variable "ALFRESCO_REINDEX_USER_NAME" {
  default = "liveindexer"
}

target "search_reindexing" {
  context = CONTEXT_DIRS.search_reindexing
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    search_reindexing_distribution = CONTEXT_DIRS.search_reindexing
  }
  args = {
    ALFRESCO_REINDEX_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_REINDEX_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_REINDEX_USER_ID = "${ALFRESCO_REINDEX_USER_ID}"
    ALFRESCO_REINDEX_USER_NAME = "${ALFRESCO_REINDEX_USER_NAME}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Enterprise Search - reindexing"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Enterprise Search - reindexing"
    "org.opencontainers.image.description" = "${PRODUCT_LINE} Enterprise Search - reindexing component"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-elasticsearch-reindexing:${image_tag("alfresco-elasticsearch-reindexing")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_TROUTER_USER_NAME" {
  default = "trouter"
}

variable "ALFRESCO_TROUTER_USER_ID" {
  default = "33016"
}

target "ats_trouter" {
  context = CONTEXT_DIRS.ats_trouter
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    ats_trouter_distribution = CONTEXT_DIRS.ats_trouter
  }
  args = {
    ALFRESCO_TROUTER_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_TROUTER_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_TROUTER_USER_NAME = "${ALFRESCO_TROUTER_USER_NAME}"
    ALFRESCO_TROUTER_USER_ID = "${ALFRESCO_TROUTER_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} ATS Trouter"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} ATS Trouter"
    "org.opencontainers.image.description" = "Alfresco Transform Service Trouter"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-transform-router:${image_tag("alfresco-transform-router")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_SFS_USER_NAME" {
  default = "sfs"
}

variable "ALFRESCO_SFS_USER_ID" {
  default = "33030"
}

target "ats_sfs" {
  context = CONTEXT_DIRS.ats_sfs
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    ats_sfs_distribution = CONTEXT_DIRS.ats_sfs
  }
  args = {
    ALFRESCO_SFS_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_SFS_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_SFS_USER_NAME = "${ALFRESCO_SFS_USER_NAME}"
    ALFRESCO_SFS_USER_ID = "${ALFRESCO_SFS_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} ATS Shared File Store"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} ATS Shared File Store"
    "org.opencontainers.image.description" = "Alfresco Transform Service ATS Shared File Store"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-shared-file-store:${image_tag("alfresco-shared-file-store-controller")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_IMAGEMAGICK_USER_NAME" {
  default = "imagemagick"
}

variable "ALFRESCO_IMAGEMAGICK_USER_ID" {
  default = "33002"
}

target "tengine_imagemagick" {
  context = CONTEXT_DIRS.tengine_imagemagick
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    tengine_imagemagick_distribution = CONTEXT_DIRS.tengine_imagemagick
  }
  args = {
    ALFRESCO_IMAGEMAGICK_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_IMAGEMAGICK_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_IMAGEMAGICK_USER_NAME = "${ALFRESCO_IMAGEMAGICK_USER_NAME}"
    ALFRESCO_IMAGEMAGICK_USER_ID = "${ALFRESCO_IMAGEMAGICK_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Transform Engine Imagemagick"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Transform Engine Imagemagick"
    "org.opencontainers.image.description" = "Alfresco Transform Engine Imagemagick"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-imagemagick:${image_tag("alfresco-transform-imagemagick")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_LIBREOFFICE_USER_NAME" {
  default = "libreoffice"
}

variable "ALFRESCO_LIBREOFFICE_USER_ID" {
  default = "33003"
}

target "tengine_libreoffice" {
  context = CONTEXT_DIRS.tengine_libreoffice
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    tengine_libreoffice_distribution = CONTEXT_DIRS.tengine_libreoffice
  }
  args = {
    ALFRESCO_LIBREOFFICE_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_LIBREOFFICE_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_LIBREOFFICE_USER_NAME = "${ALFRESCO_LIBREOFFICE_USER_NAME}"
    ALFRESCO_LIBREOFFICE_USER_ID = "${ALFRESCO_LIBREOFFICE_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Transform Engine LibreOffice"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Transform Engine LibreOffice"
    "org.opencontainers.image.description" = "Alfresco Transform Engine LibreOffice"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-libreoffice:${image_tag("alfresco-transform-libreoffice")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_MISC_USER_NAME" {
  default = "transform-misc"
}

variable "ALFRESCO_MISC_USER_ID" {
  default = "33006"
}

target "tengine_misc" {
  context = CONTEXT_DIRS.tengine_misc
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    tengine_misc_distribution = CONTEXT_DIRS.tengine_misc
  }
  args = {
    ALFRESCO_MISC_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_MISC_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_MISC_USER_NAME = "${ALFRESCO_MISC_USER_NAME}"
    ALFRESCO_MISC_USER_ID = "${ALFRESCO_MISC_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Transform Engine Misc"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Transform Engine Misc"
    "org.opencontainers.image.description" = "Alfresco Transform Engine Misc"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-transform-misc:${image_tag("alfresco-transform-misc")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_TIKA_USER_NAME" {
  default = "tika"
}

variable "ALFRESCO_TIKA_USER_ID" {
  default = "33004"
}

target "tengine_tika" {
  context = CONTEXT_DIRS.tengine_tika
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    tengine_tika_distribution = CONTEXT_DIRS.tengine_tika
  }
  args = {
    ALFRESCO_TIKA_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_TIKA_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_TIKA_USER_NAME = "${ALFRESCO_TIKA_USER_NAME}"
    ALFRESCO_TIKA_USER_ID = "${ALFRESCO_TIKA_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Transform Engine Tika"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Transform Engine Tika"
    "org.opencontainers.image.description" = "Alfresco Transform Engine Tika"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-tika:${image_tag("alfresco-transform-tika")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_PDFRENDERER_USER_NAME" {
  default = "pdf"
}

variable "ALFRESCO_PDFRENDERER_USER_ID" {
  default = "33001"
}

target "tengine_pdfrenderer" {
  context = CONTEXT_DIRS.tengine_pdfrenderer
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    tengine_pdfrenderer_distribution = CONTEXT_DIRS.tengine_pdfrenderer
  }
  args = {
    ALFRESCO_PDFRENDERER_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_PDFRENDERER_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_PDFRENDERER_USER_NAME = "${ALFRESCO_PDFRENDERER_USER_NAME}"
    ALFRESCO_PDFRENDERER_USER_ID = "${ALFRESCO_PDFRENDERER_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Transform Engine PDF Renderer"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Transform Engine PDF Renderer"
    "org.opencontainers.image.description" = "Alfresco Transform Engine PDF Renderer"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-pdf-renderer:${image_tag("alfresco-pdf-renderer-jar")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_AIO_USER_NAME" {
  default = "transform-all-in-one"
}

variable "ALFRESCO_AIO_USER_ID" {
  default = "33017"
}

target "tengine_aio" {
  context = "./tengine"
  dockerfile = "aio/Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    tengine_aio_distribution = "./tengine/aio"
    tengine_aio_imagemagick = "./tengine/imagemagick"
    tengine_aio_libreoffice = "./tengine/libreoffice"
    tengine_aio_pdfrenderer = "./tengine/pdfrenderer"
  }
  args = {
    ALFRESCO_AIO_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_AIO_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_AIO_USER_NAME = "${ALFRESCO_AIO_USER_NAME}"
    ALFRESCO_AIO_USER_ID = "${ALFRESCO_AIO_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Transform Engine All In One"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Transform Engine All In One"
    "org.opencontainers.image.description" = "Alfresco Transform Engine All In One"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-transform-core-aio:${image_tag("alfresco-transform-core-aio")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_MSTEAMS_USER_NAME" {
  default = "ms-int-user"
}

variable "ALFRESCO_MSTEAMS_USER_ID" {
  default = "33041"
}

target "connector_msteams" {
  context = CONTEXT_DIRS.connector_msteams
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    connector_msteams_distribution = CONTEXT_DIRS.connector_msteams
  }
  args = {
    ALFRESCO_MSTEAMS_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_MSTEAMS_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_MSTEAMS_USER_NAME = "${ALFRESCO_MSTEAMS_USER_NAME}"
    ALFRESCO_MSTEAMS_USER_ID = "${ALFRESCO_MSTEAMS_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Connector Microsoft Teams"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Connector Microsoft Teams"
    "org.opencontainers.image.description" = "Alfresco Connector Microsoft Teams"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-ms-teams-service:${image_tag("alfresco-ms-teams-springboot")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_MS365_USER_NAME" {
  default = "ooi-user"
}

variable "ALFRESCO_MS365_USER_ID" {
  default = "33006"
}

target "connector_ms365" {
  context = CONTEXT_DIRS.connector_ms365
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    connector_ms365_distribution = CONTEXT_DIRS.connector_ms365
  }
  args = {
    ALFRESCO_MS365_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_MS365_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_MS365_USER_NAME = "${ALFRESCO_MS365_USER_NAME}"
    ALFRESCO_MS365_USER_ID = "${ALFRESCO_MS365_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Microsoft 365 Connector"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Microsoft 365 Connector"
    "org.opencontainers.image.description" = "Alfresco Microsoft 365 Connector"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-ooi-service:${image_tag("onedrive-springboot")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_SHARE_USER_NAME" {
  default = "share"
}

variable "ALFRESCO_SHARE_USER_ID" {
  default = "33010"
}

target "share" {
  context = "./share"
  dockerfile = "Dockerfile"
  inherits = ["tomcat_base"]
  contexts = {
    tomcat_base = "target:tomcat_base"
    share_distribution = "./share/distribution"
    share_amps = "./share/amps"
    share_simple_modules = "./share/simple_modules"
  }
  args = {
    ALFRESCO_SHARE_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_SHARE_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_SHARE_USER_NAME = "${ALFRESCO_SHARE_USER_NAME}"
    ALFRESCO_SHARE_USER_ID = "${ALFRESCO_SHARE_USER_ID}"
    ALFRESCO_SHARE_ARTIFACT = "${share_editions.artifact}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Share"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Share"
    "org.opencontainers.image.description" = "Alfresco Share"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/${share_editions.image_name}:${image_tag(share_editions.artifact)}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")

  name = "share_${share_editions.name}"

  matrix = {
    share_editions = [
      {
        artifact = "alfresco-content-services-community-distribution",
        image_name = "alfresco-share-community",
        name = "community"
      },
      {
        artifact = "alfresco-content-services-share-distribution",
        image_name = "alfresco-share",
        name = "enterprise"
      }
    ]
  }
}

variable "ALFRESCO_SOLR_DIST_DIR" {
  default = "/opt/alfresco-search-services"
}

variable "ALFRESCO_BATCHINDEXER_USER_NAME" {
  default = "batchindexer"
}

variable "ALFRESCO_BATCHINDEXER_USER_ID" {
  default = "33072"
}

target "search_batch_indexing" {
  context = CONTEXT_DIRS.search_batch_indexing
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    search_batch_indexing_distribution = CONTEXT_DIRS.search_batch_indexing
  }
  args = {
    ALFRESCO_BATCHINDEXER_GROUP_ID   = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_BATCHINDEXER_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_BATCHINDEXER_USER_ID    = "${ALFRESCO_BATCHINDEXER_USER_ID}"
    ALFRESCO_BATCHINDEXER_USER_NAME  = "${ALFRESCO_BATCHINDEXER_USER_NAME}"
  }
  labels = {
    "org.label-schema.name"              = "${PRODUCT_LINE} Community Search - Batch Indexing"
    "org.opencontainers.image.title"     = "${PRODUCT_LINE} Community Search - Batch Indexing"
    "org.opencontainers.image.description" = "Alfresco Elasticsearch Community batch indexing connector"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-elasticsearch-batch-indexing:${image_tag("alfresco-elasticsearch-batch-indexing")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_SOLR_USER_NAME" {
  default = "solr"
}

variable "ALFRESCO_SOLR_USER_ID" {
  default = "33007"
}

target "search_service" {
  context = "./search/service"
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    search_service_distribution = "./search/service/distribution"
  }
  args = {
    ALFRESCO_SOLR_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_SOLR_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_SOLR_USER_NAME = "${ALFRESCO_SOLR_USER_NAME}"
    ALFRESCO_SOLR_USER_ID = "${ALFRESCO_SOLR_USER_ID}"
    ALFRESCO_SOLR_DIST_DIR = "${ALFRESCO_SOLR_DIST_DIR}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Search Service (Solr)"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Search Service (Solr)"
    "org.opencontainers.image.description" = "Alfresco Search Service (Solr)"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-search-service:${image_tag("alfresco-search-services")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

target "acc" {
  context = CONTEXT_DIRS.acc
  dockerfile = "Dockerfile"
  contexts = {
    acc_distribution = CONTEXT_DIRS.acc
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Control Center"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Control Center"
    "org.opencontainers.image.description" = "Alfresco Control Center"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-control-center:${image_tag("alfresco-control-center")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

target "adw" {
  context = CONTEXT_DIRS.adw
  dockerfile = "Dockerfile"
  contexts = {
    adw_distribution = CONTEXT_DIRS.adw
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Digital Workspace"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Digital Workspace"
    "org.opencontainers.image.description" = "Alfresco Digital Workspace"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-digital-workspace:${image_tag("alfresco-digital-workspace")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_SYNC_USER_NAME" {
  default = "dsync"
}

variable "ALFRESCO_SYNC_USER_ID" {
  default = "33020"
}

target "sync" {
  context = "./sync"
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    sync_distribution = "./sync/distribution"
    sync_connectors = "./sync/configs/connectors"
  }
  args = {
    ALFRESCO_SYNC_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_SYNC_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_SYNC_USER_NAME = "${ALFRESCO_SYNC_USER_NAME}"
    ALFRESCO_SYNC_USER_ID = "${ALFRESCO_SYNC_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Sync Service"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Sync Service"
    "org.opencontainers.image.description" = "Alfresco Sync Service"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-sync-service:${image_tag("sync-distribution")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_AUDIT_STORAGE_USER_NAME" {
  default = "auditstorage"
}

variable "ALFRESCO_AUDIT_STORAGE_USER_ID" {
  default = "33008"
}

target "audit_storage" {
  context = CONTEXT_DIRS.audit_storage
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    audit_storage_distribution = CONTEXT_DIRS.audit_storage
  }
  args = {
    ALFRESCO_AUDIT_STORAGE_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    ALFRESCO_AUDIT_STORAGE_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    ALFRESCO_AUDIT_STORAGE_USER_NAME = "${ALFRESCO_AUDIT_STORAGE_USER_NAME}"
    ALFRESCO_AUDIT_STORAGE_USER_ID = "${ALFRESCO_AUDIT_STORAGE_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Audit Storage"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} repository's Audit Storage"
    "org.opencontainers.image.description" = "Alfresco Audit Storage for repository events"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-audit-storage:${image_tag("alfresco-audit-storage-app")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "CIC_CONNECTOR_USER_NAME" {
  default = "cic-connector"
}

variable "CIC_CONNECTOR_USER_ID" {
  default = "33009"
}

target "cic_connector_bulk_ingester" {
  context = CONTEXT_DIRS.cic_connector_bulk_ingester
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    cic_connector_bulk_ingester_distribution = CONTEXT_DIRS.cic_connector_bulk_ingester
  }
  args = {
    CIC_CONNECTOR_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    CIC_CONNECTOR_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    CIC_CONNECTOR_USER_NAME = "${CIC_CONNECTOR_USER_NAME}"
    CIC_CONNECTOR_USER_ID = "${CIC_CONNECTOR_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} CIC Connector Bulk Ingester"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} repository's CIC Connector Bulk Ingester"
    "org.opencontainers.image.description" = "Alfresco CIC Connector Bulk Ingester"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-cic-connector-bulk-ingester:${image_tag("alfresco-cic-connector-bulk-ingester")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

target "cic_connector_live_ingester" {
  context = CONTEXT_DIRS.cic_connector_live_ingester
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    cic_connector_live_ingester_distribution = CONTEXT_DIRS.cic_connector_live_ingester
  }
  args = {
    CIC_CONNECTOR_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    CIC_CONNECTOR_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    CIC_CONNECTOR_USER_NAME = "${CIC_CONNECTOR_USER_NAME}"
    CIC_CONNECTOR_USER_ID = "${CIC_CONNECTOR_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} CIC Connector Live Ingester"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} repository's CIC Connector Live Ingester"
    "org.opencontainers.image.description" = "Alfresco CIC Connector Live Ingester"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-cic-connector-live-ingester:${image_tag("alfresco-cic-connector-live-ingester")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

target "cic_connector_nucleus_sync" {
  context = CONTEXT_DIRS.cic_connector_nucleus_sync
  dockerfile = "Dockerfile"
  inherits = ["java_base"]
  contexts = {
    java_base = "target:java_base"
    cic_connector_nucleus_sync_distribution = CONTEXT_DIRS.cic_connector_nucleus_sync
  }
  args = {
    CIC_CONNECTOR_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    CIC_CONNECTOR_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    CIC_CONNECTOR_USER_NAME = "${CIC_CONNECTOR_USER_NAME}"
    CIC_CONNECTOR_USER_ID = "${CIC_CONNECTOR_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} CIC Connector Nucleus Sync"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} repository's CIC Connector Nucleus Sync"
    "org.opencontainers.image.description" = "Alfresco CIC Connector Nucleus Sync"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-cic-connector-nucleus-sync:${image_tag("alfresco-cic-connector-nucleus-sync")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_PROCESS_SERVICE_USER_NAME" {
  default = "alfresco"
}
variable "ALFRESCO_PROCESS_SERVICE_ADMIN_USER_ID" {
  default = "33071"
}

target "aps-admin" {
  context = "./aps/admin"
  dockerfile = "Dockerfile"
  inherits = ["tomcat_base"]
  contexts = {
    tomcat_base = "target:tomcat_base"
    aps_admin_distribution = "./aps/admin/distribution"
    aps_admin_libs = "./aps/admin/libs"
    aps_admin_configs = "./aps/admin/configs"
  }
  args = {
    APS_ADMIN_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    APS_ADMIN_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    APS_ADMIN_USER_NAME = "${ALFRESCO_PROCESS_SERVICE_USER_NAME}"
    APS_ADMIN_USER_ID = "${ALFRESCO_PROCESS_SERVICE_ADMIN_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Process Services Admin"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Process Services Admin"
    "org.opencontainers.image.description" = "Alfresco Process Services Admin Console"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-process-services-admin:${image_tag("alfresco-process-services-admin")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}

variable "ALFRESCO_PROCESS_SERVICE_APP_USER_ID" {
  default = "33070"
}

target "aps-app" {
  context = "./aps/app"
  dockerfile = "Dockerfile"
  inherits = ["tomcat_base"]
  contexts = {
    tomcat_base = "target:tomcat_base"
    aps_app_distribution = "./aps/app/distribution"
    aps_app_libs = "./aps/app/libs"
    aps_app_configs = "./aps/app/configs"
  }
  args = {
    APS_APP_GROUP_NAME = "${ALFRESCO_GROUP_NAME}"
    APS_APP_GROUP_ID = "${ALFRESCO_GROUP_ID}"
    APS_APP_USER_NAME = "${ALFRESCO_PROCESS_SERVICE_USER_NAME}"
    APS_APP_USER_ID = "${ALFRESCO_PROCESS_SERVICE_APP_USER_ID}"
  }
  labels = {
    "org.label-schema.name" = "${PRODUCT_LINE} Process Services App"
    "org.opencontainers.image.title" = "${PRODUCT_LINE} Process Services App"
    "org.opencontainers.image.description" = "Alfresco Process Services App"
  }
  tags = ["${REGISTRY}/${REGISTRY_NAMESPACE}/alfresco-process-services:${image_tag("alfresco-process-services-app")}"]
  output = ["type=docker"]
  platforms = split(",", "${TARGETARCH}")
}
