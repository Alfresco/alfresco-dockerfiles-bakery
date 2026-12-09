name: Update AMPs artifacts for version {{ .updatecli_matrix_version }} in {{ .updatecli_self }}

scms:
  acsPackaging:
    kind: github
    spec:
      owner: Alfresco
      repository: acs-packaging
      branch: {{ .updatecli_amps_release_branch }}
      token: {{ requiredEnv "UPDATECLI_GITHUB_TOKEN" }}
      commitusingapi: true
  acsEntRepo:
    kind: github
    spec:
      owner: Alfresco
      repository: alfresco-enterprise-repo
      branch: {{ .updatecli_amps_release_branch }}
      token: {{ requiredEnv "UPDATECLI_GITHUB_TOKEN" }}
      commitusingapi: true
  acsComRepo:
    kind: github
    spec:
      owner: Alfresco
      repository: alfresco-community-repo
      branch: {{ .updatecli_amps_release_branch }}
      token: {{ requiredEnv "UPDATECLI_GITHUB_TOKEN" }}
      commitusingapi: true

{{- /* Credential env vars per trusted host (see updatecli.tpl). */}}
{{- $host_credentials := dict
      "nexus.alfresco.com" (list "NEXUS_USERNAME" "NEXUS_PASSWORD")
      "artifacts.hyland.dev" (list "CLOUDSMITH_USERNAME" "CLOUDSMITH_API_KEY") }}

sources:
{{- range $key, $artifact := .artifacts }}
  {{- if all $artifact.updatecli_xml_target $artifact.updatecli_scm_id $artifact.name }}
  src_{{ $key }}:
    name: {{ $artifact.name }}
    scmid: {{ $artifact.updatecli_scm_id }}
    kind: xml
    spec:
      file: pom.xml
      path: "{{ $artifact.updatecli_xml_target }}"
  {{- $candidates := list $artifact.source }}
  {{- with (index $.sources $artifact.source).moved_to }}
  {{- $candidates = append $candidates . }}
  {{- end }}
  {{- $env := list }}
  {{- range $candidates }}
  {{- $host := (index $.sources .).url | trimPrefix "https://" | trimPrefix "http://" | splitList "/" | first }}
  {{- $env = concat $env (default list (get $host_credentials $host)) }}
  {{- end }}
  src_{{ $key }}_resolved:
    name: {{ $artifact.name }} source and version
    {{- /* Prints "<source> <version>" for the first source publishing the pom
           version. One not published yet (e.g. Cloudsmith's cooldown) keeps
           the current pin, so a later run bumps it. A failed lookup fails. */}}
    kind: shell
    dependson:
      - src_{{ $key }}
    spec:
      shell: bash
      environments:
        - name: PATH
        {{- range uniq $env }}
        - name: {{ . }}
        {{- end }}
      command: >-
        version='{{ source (printf "src_%s" $key) }}';
        {{- range $candidates }}
        {{- $url := (index $.sources .).url }}
        {{- $creds := get $host_credentials ($url | trimPrefix "https://" | trimPrefix "http://" | splitList "/" | first) }}
        metadata=$(curl -fsS {{ with $creds }}-u "${{ index . 0 }}:${{ index . 1 }}" {{ end -}}
        '{{ $url }}/{{ $artifact.group | replace "." "/" }}/{{ $artifact.name }}/maven-metadata.xml') || exit 1;
        if grep -qF "<version>${version}</version>" <<< "$metadata"; then echo "{{ . }} ${version}"; exit 0; fi;
        {{- end }}
        echo "WARNING: {{ $artifact.name }} ${version} is not published on {{ join ", " $candidates }} yet, keeping {{ $artifact.version }}" >&2;
        echo '{{ $artifact.source }} {{ $artifact.version }}'
  {{- end }}
{{- end }}

targets:
{{- range $key, $artifact := .artifacts }}
  {{- if all $artifact.updatecli_xml_target $artifact.updatecli_scm_id $artifact.name }}
  yml_{{ $key }}:
    name: {{ $artifact.name }} yml
    kind: yaml
    sourceid: src_{{ $key }}_resolved
    transformers:
      - findsubmatch:
          pattern: '^\S+ (\S+)$'
          captureindex: 1
    spec:
      file: "{{ $.updatecli_self }}"
      key: "$.artifacts.{{ $key }}.version"
  yml_{{ $key }}_source:
    name: {{ $artifact.name }} source yml
    kind: yaml
    sourceid: src_{{ $key }}_resolved
    transformers:
      - findsubmatch:
          pattern: '^(\S+) \S+$'
          captureindex: 1
    spec:
      file: "{{ $.updatecli_self }}"
      key: "$.artifacts.{{ $key }}.source"
  {{- end }}
{{- end }}
