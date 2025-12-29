/*
 *  Copyright (c) 2025
 *
 *  This program and the accompanying materials are made available under the
 *  terms of the Apache License, Version 2.0 which is available at
 *  https://www.apache.org/licenses/LICENSE-2.0
 *
 *  SPDX-License-Identifier: Apache-2.0
 */

plugins {
    `java-library`
    id("application")
    alias(libs.plugins.shadow)
}

dependencies {
    // Runnable control-plane connector with management + control + protocol APIs
    runtimeOnly(project(":dist:bom:controlplane-base-bom"))

    // SQL persistence (Postgres) for control-plane stores (asset/policy/contract/negotiation/transfer/edr/etc.)
    runtimeOnly(project(":dist:bom:controlplane-feature-sql-bom"))

    // Demo identity (no IdentityHub)
    runtimeOnly(project(":extensions:common:iam:iam-mock"))
}

application {
    mainClass.set("org.eclipse.edc.boot.system.runtime.BaseRuntime")
}

tasks.withType<com.github.jengelman.gradle.plugins.shadow.tasks.ShadowJar> {
    mergeServiceFiles()
    archiveFileName.set("demo-connector.jar")
    duplicatesStrategy = DuplicatesStrategy.INCLUDE
}

edcBuild {
    publish.set(false)
}


