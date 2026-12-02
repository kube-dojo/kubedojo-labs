#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
crd_fields() {
  cdlab --request-timeout=8s get crd websites.example.com -o "jsonpath=$1"
}

api=$(crd_fields '{.spec.group}|{.spec.scope}|{.spec.names.plural}|{.spec.names.singular}|{.spec.names.kind}|{.spec.names.shortNames[0]}|{range .spec.versions[*]}{.name}:{.served}:{.storage}{end}|{.status.conditions[?(@.type=="Established")].status}') ||
  fail 'could not read websites.example.com'
[[ $api == 'example.com|Namespaced|websites|website|Website|ws|v1:true:true|True' ]] ||
  fail "expected an established namespaced Website API with alias ws and served/storage v1, got [$api]"
cdlab discovery example.com websites.example.com || exit 1

schema=$(crd_fields '{range .spec.versions[0].schema.openAPIV3Schema.required[*]}{.}{","}{end}|{range .spec.versions[0].schema.openAPIV3Schema.properties.spec.required[*]}{.}{","}{end}|{.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.domain.type}|{.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.replicas.type}|{.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.replicas.minimum}|{.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.replicas.maximum}|{.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.replicas.default}') ||
  fail 'could not read the Website schema'
[[ $schema == 'spec,|domain,|string|integer|1|10|1' ]] ||
  fail "expected required spec.domain and optional integer replicas bounded 1 to 10 and defaulting to 1, got [$schema]"

columns=$(crd_fields '{range .spec.versions[0].additionalPrinterColumns[*]}{.name}:{.type}:{.jsonPath}{"|"}{end}') ||
  fail 'could not read the Website printer columns'
[[ $columns == 'Domain:string:.spec.domain|Replicas:integer:.spec.replicas|Age:date:.metadata.creationTimestamp|' ]] ||
  fail "expected Domain, Replicas, and Age from the module's fields, got [$columns]"
echo 'PASS: Website v1 is established, discoverable, and has the expected schema and columns.'
