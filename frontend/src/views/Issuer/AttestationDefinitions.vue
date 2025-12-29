<template>
  <div class="page-container">
    <el-card>
      <template #header>
        <span>Attestation Definitions</span>
      </template>
      <el-empty description="This page is under construction. Core functionality will be implemented." />
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from "vue"

onMounted(() => {
  console.log("AttestationDefinitions mounted")
})
</script>

<style scoped>
.page-container {
  padding: 20px;
}
</style>
