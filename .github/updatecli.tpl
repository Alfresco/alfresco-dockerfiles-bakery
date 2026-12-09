name: Update Artifacts for version {{ .updatecli_matrix_version }} in {{ .updatecli_self }}

{{- /* Credential env vars per trusted host. Sources on any other host are
       queried anonymously so credentials never leak to a third-party
       repository. */}}
{{- $host_credentials := dict
      "nexus.alfresco.com" (list "NEXUS_USERNAME" "NEXUS_PASSWORD")
      "artifacts.hyland.dev" (list "CLOUDSMITH_USERNAME" "CLOUDSMITH_API_KEY") }}

sources:
{{- range $key, $artifact := .artifacts }}
  {{- if all $artifact.updatecli_matrix_component_key $artifact.group $artifact.name }}
  {{- $source := index $.sources $artifact.source }}
  {{- /* New versions are discovered where the source has moved to first, then
         on the source itself, which still holds release lines (e.g. older APS)
         that were not carried over. */}}
  {{- $repos := list $source }}
  {{- if $source.moved_to }}
  {{- $repos = list (index $.sources $source.moved_to) $source }}
  {{- end }}
  src_{{ $key }}:
    name: {{ $artifact.name }}
    kind: maven
    spec:
      {{- if $source.moved_to }}
      repositories:
      {{- range $repos }}
      {{- $hostpath := .url | trimPrefix "https://" | trimPrefix "http://" }}
        - {{ with get $host_credentials ($hostpath | splitList "/" | first) }}{{ requiredEnv (index . 0) }}:{{ requiredEnv (index . 1) }}@{{ end }}{{ $hostpath }}
      {{- end }}
      {{- else }}
      {{- $hostpath := $source.url | trimPrefix "https://" | trimPrefix "http://" }}
      repository: {{ with get $host_credentials ($hostpath | splitList "/" | first) }}{{ requiredEnv (index . 0) }}:{{ requiredEnv (index . 1) }}@{{ end }}{{ $hostpath }}
      {{- end }}
      groupid: {{ $artifact.group }}
      artifactid: {{ $artifact.name}}
      {{- $matrix_filter := index $ "matrix" $.updatecli_matrix_version $artifact.updatecli_matrix_component_key }}
      {{- if $matrix_filter }}
      {{- $pattern := index $matrix_filter "pattern" }}
      {{- $version := index $matrix_filter "version" }}
      versionFilter:
        kind: {{ if $pattern }}regex{{ else }}semver{{ end }}
        pattern: >-
          {{- if $pattern }}
          ^{{ $version }}{{ $pattern }}$
          {{- else }}
          {{ $version }}
          {{- end }}
      {{- end }}
  {{- if $source.moved_to }}
  {{- $orig_host := $source.url | trimPrefix "https://" | trimPrefix "http://" | splitList "/" | first }}
  {{- $orig_creds := get $host_credentials $orig_host }}
  src_{{ $key }}_source:
    name: {{ $artifact.name }} source
    {{- /* Keep the current source while it still publishes the version, otherwise switch to where it moved. */}}
    kind: shell
    dependson:
      - src_{{ $key }}
    spec:
      shell: bash
      environments:
        - name: PATH
        {{- range (default list $orig_creds) }}
        - name: {{ . }}
        {{- end }}
      {{- /* A failed lookup must abort rather than switch the source. */}}
      command: >-
        metadata=$(curl -fsS {{ with $orig_creds }}-u "${{ index . 0 }}:${{ index . 1 }}" {{ end -}}
        '{{ $source.url }}/{{ $artifact.group | replace "." "/" }}/{{ $artifact.name }}/maven-metadata.xml') || exit 1;
        if grep -qF '<version>{{ source (printf "src_%s" $key) }}</version>' <<< "$metadata";
        then echo {{ $artifact.source }}; else echo {{ $source.moved_to }}; fi
  src_{{ $key }}_version:
    name: {{ $artifact.name }} version
    {{- /* Only bump the version once its source has been resolved. */}}
    kind: shell
    dependson:
      - src_{{ $key }}
      - src_{{ $key }}_source
    spec:
      command: echo '{{ source (printf "src_%s" $key) }}'
  {{- end }}
  {{- end }}
{{- end }}

targets:
{{- range $key, $artifact := .artifacts }}
  {{- if all $artifact.updatecli_matrix_component_key $artifact.group $artifact.name }}
  yml_{{ $key }}:
    name: {{ $artifact.name }} yml
    kind: yaml
    sourceid: src_{{ $key }}{{ if (index $.sources $artifact.source).moved_to }}_version{{ end }}
    spec:
      file: "{{ $.updatecli_self }}"
      key: "$.artifacts.{{ $key }}.version"
  {{- if (index $.sources $artifact.source).moved_to }}
  yml_{{ $key }}_source:
    name: {{ $artifact.name }} source yml
    kind: yaml
    sourceid: src_{{ $key }}_source
    spec:
      file: "{{ $.updatecli_self }}"
      key: "$.artifacts.{{ $key }}.source"
  {{- end }}
  {{- end }}
{{- end }}
