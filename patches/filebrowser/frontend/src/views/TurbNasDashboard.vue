<template>
  <div class="dashboard turbnas-dashboard">
    <header-bar show-menu show-logo>
      <h1 class="tnas-brand-title">Dashboard</h1>
      <router-link to="/files/" class="button tnas-files-link" aria-label="Abrir arquivos">
        <i class="material-icons">folder_open</i>
        <span>Arquivos</span>
      </router-link>
      <span class="tnas-live" :class="{ offline: dashboardError }">
        <span class="tnas-live-dot"></span>
        {{ dashboardError ? "Dados indisponíveis" : "Monitoramento ativo" }}
      </span>
    </header-bar>

    <section class="tnas-heading">
      <div>
        <p class="tnas-eyebrow">TURBNAS / CENTRAL DO SERVIDOR</p>
        <h2>Visão geral</h2>
        <p class="tnas-subtitle">Estado e atividade do seu servidor em tempo real.</p>
      </div>
      <button class="button tnas-refresh" type="button" @click="refreshAll" :disabled="loading">
        <i class="material-icons">refresh</i>
        {{ loading ? "Atualizando..." : "Atualizar" }}
      </button>
    </section>

    <div v-if="dashboardError" class="tnas-alert tnas-alert-error" role="alert">
      <i class="material-icons">error_outline</i>
      <div>
        <strong>Não foi possível atualizar a Dashboard</strong>
        <p>{{ dashboardError }}</p>
        <small>Verifique a conexão com o servidor. O painel tentará novamente automaticamente.</small>
      </div>
    </div>

    <div v-if="metrics?.warnings?.length" class="tnas-alert tnas-alert-warning" role="status">
      <i class="material-icons">warning_amber</i>
      <div>
        <strong>Monitoramento parcial</strong>
        <p v-for="warning in metrics.warnings" :key="warning">{{ warning }}</p>
      </div>
    </div>

    <div class="tnas-tabs" role="group" aria-label="Seções do TurbNas">
      <button v-for="tab in tabs" :key="tab.id" type="button"
        :class="{ active: activeTab === tab.id }" @click="activeTab = tab.id">
        <i class="material-icons">{{ tab.icon }}</i>{{ tab.label }}
      </button>
    </div>

    <template v-if="activeTab === 'overview'">
      <div class="tnas-grid tnas-metrics-grid">
        <article class="tnas-card tnas-stat-card">
          <div class="tnas-card-top">
            <span>Armazenamento</span><i class="material-icons">storage</i>
          </div>
          <strong class="tnas-stat-value">{{ metrics?.storage ? formatBytes(metrics.storage.used) : "—" }}</strong>
          <p>{{ metrics?.storage ? formatBytes(metrics.storage.free) + " disponíveis" : "Sem dados do armazenamento" }}</p>
          <div class="tnas-progress"><span :style="{ width: (metrics?.storage?.usedPercent || 0) + '%' }"></span></div>
          <small>{{ metrics?.storage ? metrics.storage.usedPercent.toFixed(1) + "% utilizado · " + formatBytes(metrics.storage.total) + " total" : "—" }}</small>
        </article>

        <article class="tnas-card tnas-stat-card">
          <div class="tnas-card-top">
            <span>Memória RAM</span><i class="material-icons">memory</i>
          </div>
          <strong class="tnas-stat-value">{{ metrics?.memory ? formatBytes(metrics.memory.used) : "—" }}</strong>
          <p>{{ metrics?.memory ? formatBytes(metrics.memory.free) + " disponíveis" : "Sem dados de memória" }}</p>
          <div class="tnas-progress"><span :style="{ width: (metrics?.memory?.usedPercent || 0) + '%' }"></span></div>
          <small>{{ metrics?.memory ? metrics.memory.usedPercent.toFixed(1) + "% utilizada · " + formatBytes(metrics.memory.total) + " total" : "—" }}</small>
        </article>

        <article class="tnas-card tnas-stat-card">
          <div class="tnas-card-top">
            <span>Leitura do disco</span><i class="material-icons">download</i>
          </div>
          <strong class="tnas-stat-value">{{ metrics?.diskIO?.available ? formatRate(metrics.diskIO.readBytesPerSecond) : "—" }}</strong>
          <p>Dados lidos por segundo</p>
          <small>{{ metrics?.diskIO?.available ? "Métrica fornecida pelo Android" : "Métrica não disponível neste dispositivo" }}</small>
        </article>

        <article class="tnas-card tnas-stat-card">
          <div class="tnas-card-top">
            <span>Gravação do disco</span><i class="material-icons">upload</i>
          </div>
          <strong class="tnas-stat-value">{{ metrics?.diskIO?.available ? formatRate(metrics.diskIO.writeBytesPerSecond) : "—" }}</strong>
          <p>Dados gravados por segundo</p>
          <small>{{ metrics?.diskIO?.available ? "Métrica fornecida pelo Android" : "Métrica não disponível neste dispositivo" }}</small>
        </article>
      </div>

      <div class="tnas-grid tnas-overview-grid">
        <article class="tnas-card">
          <div class="tnas-section-heading">
            <div><h3>Servidor</h3><p>Informações da instância atual</p></div>
            <span class="tnas-status" :class="{ offline: dashboardError }">
              <span></span>{{ dashboardError ? "Sem resposta" : "Online" }}
            </span>
          </div>
          <dl class="tnas-details">
            <div><dt>Endereço de rede</dt><dd v-if="metrics?.addresses?.length">
              <span v-for="ip in metrics.addresses" :key="ip" class="tnas-ip">{{ ip }}:{{ metrics.port }}</span>
            </dd><dd v-else>IP não identificado</dd></div>
            <div><dt>Endereço de escuta</dt><dd>{{ metrics?.address || "—" }}</dd></div>
            <div><dt>Porta</dt><dd>{{ metrics?.port || "—" }}</dd></div>
            <div><dt>Tempo ligado</dt><dd>{{ formatUptime(metrics?.uptimeSeconds || 0) }}</dd></div>
            <div><dt>Diretório raiz</dt><dd class="tnas-path">{{ metrics?.root || "—" }}</dd></div>
          </dl>
        </article>

        <article class="tnas-card">
          <div class="tnas-section-heading">
            <div><h3>Atividade recente</h3><p>Dispositivos vistos nos últimos minutos</p></div>
            <button class="tnas-text-button" type="button" @click="activeTab = 'devices'">Ver dispositivos</button>
          </div>
          <div v-if="devices.length" class="tnas-device-mini-list">
            <div v-for="device in devices.slice(0, 4)" :key="device.ip + device.username" class="tnas-device-mini">
              <i class="material-icons">devices</i>
              <div><strong>{{ device.username }}</strong><small>{{ device.ip }} · {{ relativeTime(device.lastSeen) }}</small></div>
              <span class="tnas-presence" :class="{ inactive: !device.active }">{{ device.active ? "Ativo" : "Recente" }}</span>
            </div>
          </div>
          <p v-else class="tnas-empty">Nenhum dispositivo autenticado foi registrado ainda.</p>
        </article>
      </div>

      <article class="tnas-card tnas-transfer-summary">
        <div class="tnas-section-heading">
          <div><h3>Transferências</h3><p>Operações observadas pelo servidor</p></div>
          <button class="tnas-text-button" type="button" @click="activeTab = 'transfers'">Gerenciar transferências</button>
        </div>
        <div class="tnas-summary-numbers">
          <div><strong>{{ activeTransfers.length }}</strong><span>Em andamento</span></div>
          <div><strong>{{ completedTransfers }}</strong><span>Concluídas recentes</span></div>
          <div><strong>{{ failedTransfers }}</strong><span>Com falha</span></div>
        </div>
      </article>
    </template>

    <template v-else-if="activeTab === 'devices'">
      <section class="tnas-card">
        <div class="tnas-section-heading">
          <div><h3>Dispositivos e sessões</h3><p>Clientes autenticados observados pelo servidor. Ativo significa atividade nos últimos 60 segundos.</p></div>
          <span class="tnas-count">{{ devices.length }} registrados</span>
        </div>
        <div v-if="devices.length" class="tnas-table-wrap">
          <table class="tnas-table">
            <thead><tr><th>Usuário</th><th>Endereço IP</th><th>Estado</th><th>Última atividade</th><th>Requisições</th></tr></thead>
            <tbody>
              <tr v-for="device in devices" :key="device.ip + device.username">
                <td>{{ device.username }}</td><td>{{ device.ip }}</td>
                <td><span class="tnas-presence" :class="{ inactive: !device.active }">{{ device.active ? "Ativo" : "Inativo" }}</span></td>
                <td>{{ relativeTime(device.lastSeen) }}</td><td>{{ device.requests }}</td>
              </tr>
            </tbody>
          </table>
        </div>
        <p v-else class="tnas-empty">Nenhum dispositivo foi registrado. Os clientes aparecerão após realizarem uma solicitação autenticada.</p>
      </section>
    </template>

    <template v-else-if="activeTab === 'transfers'">
      <section class="tnas-card">
        <div class="tnas-section-heading">
          <div><h3>Transferências do servidor</h3><p>Uploads e downloads em execução e histórico recente.</p></div>
          <span class="tnas-count">{{ activeTransfers.length }} em andamento</span>
        </div>
        <div v-if="transfers.length" class="tnas-table-wrap">
          <table class="tnas-table">
            <thead><tr><th>Operação</th><th>Usuário / IP</th><th>Arquivo</th><th>Progresso</th><th>Estado</th></tr></thead>
            <tbody>
              <tr v-for="transfer in transfers.slice(0, 25)" :key="transfer.id">
                <td>{{ transfer.direction === "upload" ? "Upload" : "Download" }}</td>
                <td>{{ transfer.username }}<small class="tnas-cell-secondary">{{ transfer.ip }}</small></td>
                <td class="tnas-path">{{ transfer.path }}</td>
                <td>
                  <div class="tnas-transfer-progress">
                    <div class="tnas-progress"><span :style="{ width: transferPercent(transfer) + '%' }"></span></div>
                    <small>{{ formatBytes(transfer.bytes) }}<template v-if="transfer.totalBytes > 0"> / {{ formatBytes(transfer.totalBytes) }}</template> · {{ formatRate(transferSpeed(transfer)) }}</small>
                  </div>
                </td>
                <td><span class="tnas-transfer-state" :class="transfer.status">{{ transferStatus(transfer.status) }}</span></td>
              </tr>
            </tbody>
          </table>
        </div>
        <p v-else class="tnas-empty">Nenhuma transferência foi registrada nesta execução do servidor.</p>
      </section>

      <section class="tnas-card">
        <div class="tnas-section-heading">
          <div><h3>Fila de uploads deste navegador</h3><p>Fila local do File Browser, com progresso e cancelamento.</p></div>
          <button class="button tnas-danger-button" type="button" @click="cancelUploads"
            :disabled="!activeUploads.length && !uploadStore.pendingUploadCount">Cancelar fila</button>
        </div>
        <div v-if="activeUploads.length" class="tnas-local-upload-list">
          <div v-for="upload in activeUploads" :key="upload.path + upload.name" class="tnas-local-upload">
            <div><strong>{{ upload.name }}</strong><small>{{ upload.path }}</small></div>
            <div class="tnas-progress"><span :style="{ width: localUploadPercent(upload) + '%' }"></span></div>
            <small>{{ localUploadPercent(upload).toFixed(0) }}%</small>
          </div>
        </div>
        <p v-else class="tnas-empty">Não há uploads ativos neste navegador.</p>
        <p v-if="uploadStore.pendingUploadCount" class="tnas-muted">{{ uploadStore.pendingUploadCount }} arquivo(s) aguardando na fila.</p>
      </section>
    </template>

    <template v-else>
      <section class="tnas-card">
        <div class="tnas-section-heading"><div><h3>Aparência</h3><p>Escolha um tema para esta instalação neste navegador.</p></div></div>
        <div class="tnas-theme-grid">
          <button v-for="theme in themes" :key="theme.value" type="button"
            class="tnas-theme-option" :class="['theme-' + theme.value, { selected: selectedTheme === theme.value }]"
            @click="chooseTheme(theme.value)">
            <span class="tnas-theme-preview"><i></i><i></i><i></i></span>
            <strong>{{ theme.label }}</strong><small>{{ theme.description }}</small>
            <span v-if="selectedTheme === theme.value" class="tnas-theme-selected"><i class="material-icons">check_circle</i> Ativo</span>
          </button>
        </div>
      </section>

      <section class="tnas-card">
        <div class="tnas-section-heading"><div><h3>Configurações do servidor</h3><p>As alterações são salvas e aplicadas após reiniciar o TurbNas.</p></div></div>
        <form class="tnas-config-form" @submit.prevent="saveConfig">
          <label>Porta HTTP<input v-model="config.port" inputmode="numeric" type="number" min="1024" max="65535" required /></label>
          <label>Diretório raiz<input v-model="config.root" type="text" required /></label>
          <p class="tnas-muted">O diretório precisa existir e estar acessível pelo Termux. A alteração da raiz muda o armazenamento disponibilizado aos usuários.</p>
          <div v-if="configMessage" class="tnas-alert" :class="configError ? 'tnas-alert-error' : 'tnas-alert-success'">{{ configMessage }}</div>
          <button class="button tnas-save-button" type="submit" :disabled="savingConfig">{{ savingConfig ? "Salvando..." : "Salvar configurações" }}</button>
        </form>
      </section>
    </template>

    <footer class="tnas-footer">TurbNas · Painel de gerenciamento · Atualização automática a cada 5 segundos</footer>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, onUnmounted, reactive, ref } from "vue";
import HeaderBar from "@/components/header/HeaderBar.vue";
import { fetchJSON, fetchURL } from "@/api/utils";
import { useUploadStore } from "@/stores/upload";
import { getMediaPreference, getTheme, setTheme } from "@/utils/theme";

interface DiskStats { total: number; used: number; free: number; usedPercent: number }
interface Metrics {
  status: string; addresses: string[]; address: string; port: string; root: string;
  uptimeSeconds: number; storage?: DiskStats; memory?: DiskStats;
  diskIO: { readBytesPerSecond: number; writeBytesPerSecond: number; available: boolean };
  warnings: string[];
}
interface Device { ip: string; username: string; lastSeen: string; lastPath: string; requests: number; active: boolean }
interface Transfer {
  id: number; ip: string; username: string; direction: string; path: string;
  totalBytes: number; bytes: number; startedAt: string; finishedAt?: string; status: string;
}
interface ServerConfig { port: string; root: string; requiresRestart?: boolean }

const tabs = [
  { id: "overview", label: "Visão geral", icon: "space_dashboard" },
  { id: "devices", label: "Dispositivos", icon: "devices" },
  { id: "transfers", label: "Transferências", icon: "sync_alt" },
  { id: "settings", label: "Configurações", icon: "settings" },
];
const themes: { value: UserTheme; label: string; description: string }[] = [
  { value: "light", label: "Claro", description: "Interface clara e minimalista" },
  { value: "dark", label: "Escuro", description: "Tons escuros e contraste suave" },
  { value: "retro80", label: "Anos 80", description: "Synthwave, neon e roxo" },
  { value: "retro90", label: "Anos 90", description: "Estética clássica dos anos 90" },
];

const activeTab = ref("overview");
const loading = ref(false);
const dashboardError = ref("");
const metrics = ref<Metrics | null>(null);
const devices = ref<Device[]>([]);
const transfers = ref<Transfer[]>([]);
const selectedTheme = ref<UserTheme>(getTheme() || getMediaPreference());
const savingConfig = ref(false);
const configMessage = ref("");
const configError = ref(false);
const config = reactive<ServerConfig>({ port: "8080", root: "/storage/emulated/0" });
const uploadStore = useUploadStore();
const activeUploads = computed(() => Array.from(uploadStore.activeUploads));
const activeTransfers = computed(() => transfers.value.filter((transfer) => transfer.status === "running"));
const completedTransfers = computed(() => transfers.value.filter((transfer) => transfer.status === "completed").length);
const failedTransfers = computed(() => transfers.value.filter((transfer) => transfer.status === "failed").length);
let refreshTimer: number | undefined;

function formatBytes(value: number): string {
  if (!Number.isFinite(value) || value < 0) return "—";
  if (value === 0) return "0 B";
  const units = ["B", "KB", "MB", "GB", "TB"];
  const index = Math.min(Math.floor(Math.log(value) / Math.log(1024)), units.length - 1);
  return (value / Math.pow(1024, index)).toFixed(index === 0 ? 0 : 1) + " " + units[index];
}
function formatRate(value: number): string { return formatBytes(value) + "/s"; }
function formatUptime(value: number): string {
  const seconds = Math.max(0, Math.floor(value));
  const days = Math.floor(seconds / 86400);
  const hours = Math.floor((seconds % 86400) / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  const rest = seconds % 60;
  return (days ? days + "d " : "") + hours + "h " + minutes + "m " + rest + "s";
}
function relativeTime(value: string): string {
  const elapsed = Math.max(0, Math.floor((Date.now() - new Date(value).getTime()) / 1000));
  if (elapsed < 5) return "agora";
  if (elapsed < 60) return "há " + elapsed + " s";
  if (elapsed < 3600) return "há " + Math.floor(elapsed / 60) + " min";
  return "há " + Math.floor(elapsed / 3600) + " h";
}
function transferPercent(transfer: Transfer): number {
  if (transfer.totalBytes <= 0) return transfer.status === "completed" ? 100 : 0;
  return Math.min(100, Math.max(0, (transfer.bytes / transfer.totalBytes) * 100));
}
function transferSpeed(transfer: Transfer): number {
  const elapsed = Math.max(1, (Date.now() - new Date(transfer.startedAt).getTime()) / 1000);
  return transfer.bytes / elapsed;
}
function transferStatus(status: string): string {
  if (status === "running") return "Em andamento";
  if (status === "completed") return "Concluída";
  if (status === "failed") return "Falhou";
  return status;
}
function localUploadPercent(upload: any): number {
  const sent = upload.rawProgress?.sentBytes ?? upload.sentBytes ?? 0;
  return upload.totalBytes > 0 ? Math.min(100, Math.max(0, (sent / upload.totalBytes) * 100)) : 0;
}
async function refreshAll() {
  loading.value = true;
  const results = await Promise.allSettled([
    fetchJSON<Metrics>("/api/turbnas/metrics"),
    fetchJSON<Device[]>("/api/turbnas/devices"),
    fetchJSON<Transfer[]>("/api/turbnas/transfers"),
  ]);
  if (results[0].status === "fulfilled") {
    metrics.value = results[0].value;
    dashboardError.value = "";
  } else {
    dashboardError.value = results[0].reason instanceof Error
      ? results[0].reason.message : "Falha ao consultar o servidor.";
  }
  if (results[1].status === "fulfilled") devices.value = results[1].value;
  if (results[2].status === "fulfilled") transfers.value = results[2].value;
  loading.value = false;
}
async function loadConfig() {
  try {
    const current = await fetchJSON<ServerConfig>("/api/turbnas/settings");
    config.port = current.port;
    config.root = current.root;
  } catch (error) {
    configMessage.value = error instanceof Error ? error.message : "Não foi possível carregar as configurações.";
    configError.value = true;
  }
}
function chooseTheme(theme: UserTheme) {
  selectedTheme.value = theme;
  setTheme(theme);
}
async function saveConfig() {
  savingConfig.value = true;
  configMessage.value = "";
  configError.value = false;
  try {
    const response = await fetchURL("/api/turbnas/settings", {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ port: String(config.port), root: config.root.trim() }),
    });
    const saved = await response.json() as ServerConfig;
    config.port = saved.port;
    config.root = saved.root;
    configMessage.value = "Configurações salvas. Reinicie o servidor com o comando turbnas restart para aplicar as alterações.";
  } catch (error) {
    configError.value = true;
    configMessage.value = error instanceof Error ? error.message : "Não foi possível salvar as configurações.";
  } finally {
    savingConfig.value = false;
  }
}
function cancelUploads() { uploadStore.abort(); }

onMounted(() => {
  void refreshAll();
  void loadConfig();
  refreshTimer = window.setInterval(() => void refreshAll(), 5000);
});
onUnmounted(() => {
  if (refreshTimer !== undefined) window.clearInterval(refreshTimer);
});
</script>

<style scoped>
.turbnas-dashboard { color: var(--textSecondary); padding-bottom: 2em; }
.turbnas-dashboard header { display:flex; align-items:center; gap:1em; }
.tnas-brand-title { font-size:1.05em; font-weight:650; margin:0; }
.tnas-live { display:flex; align-items:center; gap:.45em; margin-left:0; color:#239b61; font-size:.76em; }
.tnas-files-link { display:flex; align-items:center; gap:.4em; margin-left:auto; padding:.5em .8em; text-decoration:none; white-space:nowrap; font-size:.78em; }
.tnas-files-link i { font-size:1.25em; }
.tnas-live.offline { color:var(--red); }
.tnas-live-dot,.tnas-status > span { width:.55em; height:.55em; border-radius:50%; background:#26a269; display:inline-block; }
.tnas-heading { display:flex; align-items:center; justify-content:space-between; gap:1em; margin:1.5em 0 1em; }
.tnas-heading h2 { margin:.15em 0; font-size:1.65em; letter-spacing:-.035em; }
.tnas-eyebrow { color:var(--textPrimary); font-size:.68em; letter-spacing:.12em; font-weight:700; margin:0; }
.tnas-subtitle,.tnas-section-heading p { color:var(--textPrimary); font-size:.83em; margin:.3em 0 0; }
.tnas-refresh { display:flex; gap:.4em; align-items:center; }
.tnas-refresh i { font-size:1.2em; }
.tnas-tabs { display:flex; gap:.35em; overflow-x:auto; border-bottom:1px solid var(--borderPrimary); margin-bottom:1em; }
.tnas-tabs button { background:none; border:0; color:var(--textPrimary); padding:.8em .95em; white-space:nowrap; display:flex; align-items:center; gap:.4em; cursor:pointer; border-bottom:2px solid transparent; }
.tnas-tabs button i { font-size:1.15em; }
.tnas-tabs button.active { color:var(--blue); border-bottom-color:var(--blue); font-weight:600; }
.tnas-grid { display:grid; gap:1em; margin-bottom:1em; }
.tnas-metrics-grid { grid-template-columns:repeat(4,minmax(0,1fr)); }
.tnas-overview-grid { grid-template-columns:repeat(2,minmax(0,1fr)); }
.tnas-card { background:var(--surfacePrimary); border:1px solid var(--borderPrimary); border-radius:.85em; padding:1.2em; margin-bottom:1em; min-width:0; box-shadow:0 2px 8px rgba(0,0,0,.025); }
.tnas-stat-card { margin:0; }
.tnas-card-top,.tnas-section-heading { display:flex; align-items:flex-start; justify-content:space-between; gap:1em; }
.tnas-card-top { color:var(--textPrimary); font-size:.82em; font-weight:600; }
.tnas-card-top i { color:var(--blue); font-size:1.3em; }
.tnas-stat-value { display:block; font-size:1.65em; letter-spacing:-.04em; margin:.65em 0 .15em; }
.tnas-stat-card p { color:var(--textPrimary); font-size:.78em; margin:.25em 0 .8em; }
.tnas-stat-card small { display:block; color:var(--textPrimary); font-size:.7em; margin-top:.5em; }
.tnas-progress { height:.42em; background:var(--surfaceSecondary); border-radius:99px; overflow:hidden; }
.tnas-progress span { display:block; height:100%; max-width:100%; background:var(--blue); border-radius:inherit; transition:width .25s ease; }
.tnas-section-heading { margin-bottom:1em; align-items:center; }
.tnas-section-heading h3 { margin:0; font-size:1.05em; font-weight:650; }
.tnas-status,.tnas-presence { display:inline-flex; align-items:center; gap:.4em; border-radius:99px; padding:.35em .65em; background:rgba(38,162,105,.11); color:#239b61; font-size:.72em; white-space:nowrap; }
.tnas-status.offline,.tnas-presence.inactive { background:var(--surfaceSecondary); color:var(--textPrimary); }
.tnas-status.offline > span { background:var(--textPrimary); }
.tnas-details { margin:0; }
.tnas-details > div { display:flex; justify-content:space-between; gap:1em; padding:.7em 0; border-bottom:1px solid var(--divider); font-size:.82em; }
.tnas-details > div:last-child { border:0; }
.tnas-details dt { color:var(--textPrimary); }
.tnas-details dd { margin:0; text-align:right; overflow-wrap:anywhere; }
.tnas-ip { display:block; }
.tnas-path { max-width:24em; overflow-wrap:anywhere; }
.tnas-device-mini-list { display:flex; flex-direction:column; }
.tnas-device-mini { display:flex; align-items:center; gap:.7em; padding:.7em 0; border-bottom:1px solid var(--divider); }
.tnas-device-mini:last-child { border:0; }
.tnas-device-mini > i { color:var(--textPrimary); font-size:1.35em; }
.tnas-device-mini > div { flex:1; min-width:0; }
.tnas-device-mini strong,.tnas-device-mini small { display:block; }
.tnas-device-mini strong { font-size:.82em; }
.tnas-device-mini small { color:var(--textPrimary); font-size:.72em; margin-top:.2em; }
.tnas-presence { font-size:.68em; }
.tnas-empty { color:var(--textPrimary); text-align:center; padding:1.6em .5em; font-size:.85em; }
.tnas-text-button { background:none; border:0; color:var(--blue); cursor:pointer; font-size:.78em; white-space:nowrap; }
.tnas-summary-numbers { display:grid; grid-template-columns:repeat(3,1fr); gap:.6em; }
.tnas-summary-numbers div { display:flex; flex-direction:column; gap:.2em; padding:.8em; border-radius:.65em; background:var(--surfaceSecondary); }
.tnas-summary-numbers strong { font-size:1.4em; }
.tnas-summary-numbers span { color:var(--textPrimary); font-size:.72em; }
.tnas-count { color:var(--textPrimary); font-size:.76em; }
.tnas-table-wrap { overflow-x:auto; }
.tnas-table { border-collapse:collapse; width:100%; font-size:.8em; }
.tnas-table th,.tnas-table td { text-align:left; padding:.8em .65em; border-bottom:1px solid var(--divider); vertical-align:middle; }
.tnas-table th { color:var(--textPrimary); font-size:.88em; font-weight:600; }
.tnas-table tr:last-child td { border:0; }
.tnas-cell-secondary { display:block; color:var(--textPrimary); font-size:.85em; margin-top:.2em; }
.tnas-transfer-progress { min-width:8em; }
.tnas-transfer-progress small { display:block; color:var(--textPrimary); font-size:.72em; margin-top:.25em; }
.tnas-transfer-state { font-size:.75em; }
.tnas-transfer-state.running { color:var(--blue); }
.tnas-transfer-state.failed { color:var(--red); }
.tnas-transfer-state.completed { color:#239b61; }
.tnas-local-upload-list { display:flex; flex-direction:column; gap:1em; }
.tnas-local-upload { display:grid; grid-template-columns:minmax(0,1fr) minmax(7em,.7fr) 3em; align-items:center; gap:1em; }
.tnas-local-upload strong,.tnas-local-upload small { display:block; overflow-wrap:anywhere; }
.tnas-local-upload strong { font-size:.82em; }
.tnas-local-upload small { color:var(--textPrimary); font-size:.7em; margin-top:.2em; }
.tnas-muted { color:var(--textPrimary); font-size:.76em; }
.tnas-danger-button { background:#c94444; color:white; border:0; }
.tnas-danger-button:disabled { opacity:.45; cursor:not-allowed; }
.tnas-config-form { display:flex; flex-direction:column; gap:.9em; max-width:42em; }
.tnas-config-form label { display:flex; flex-direction:column; gap:.35em; color:var(--textPrimary); font-size:.8em; font-weight:600; }
.tnas-config-form input { width:100%; box-sizing:border-box; padding:.75em; background:var(--background); color:var(--textSecondary); border:1px solid var(--borderPrimary); border-radius:.5em; }
.tnas-save-button { align-self:flex-start; }
.tnas-theme-grid { display:grid; grid-template-columns:repeat(4,minmax(0,1fr)); gap:.8em; }
.tnas-theme-option { display:flex; flex-direction:column; align-items:flex-start; gap:.4em; padding:.7em; text-align:left; background:var(--background); border:2px solid var(--borderPrimary); color:var(--textSecondary); border-radius:.7em; cursor:pointer; }
.tnas-theme-option.selected { border-color:var(--blue); }
.tnas-theme-preview { width:100%; height:3.2em; display:flex; flex-direction:column; justify-content:center; gap:.25em; border-radius:.35em; padding:.5em; box-sizing:border-box; background:#f1f2f4; }
.tnas-theme-preview i { display:block; height:.35em; width:80%; border-radius:99px; background:#c3c8d0; }
.tnas-theme-preview i:nth-child(2) { width:58%; }
.tnas-theme-preview i:nth-child(3) { width:35%; }
.theme-dark .tnas-theme-preview { background:#20242d; }.theme-dark .tnas-theme-preview i { background:#687183; }
.theme-retro80 .tnas-theme-preview { background:#211033; }.theme-retro80 .tnas-theme-preview i { background:#ed48cc; }
.theme-retro90 .tnas-theme-preview { background:#c0c0c0; border:2px outset #fff; border-radius:0; }.theme-retro90 .tnas-theme-preview i { background:#000080; border-radius:0; }
.tnas-theme-option strong { font-size:.8em; }.tnas-theme-option small { color:var(--textPrimary); font-size:.68em; }
.tnas-theme-selected { display:flex; align-items:center; gap:.25em; color:var(--blue); font-size:.68em; }.tnas-theme-selected i { font-size:1.1em; }
.tnas-alert { display:flex; align-items:flex-start; gap:.7em; padding:.9em 1em; border-radius:.65em; margin:0 0 1em; font-size:.84em; }
.tnas-alert > i { font-size:1.25em; }
.tnas-alert p { margin:.25em 0; }.tnas-alert small { color:inherit; opacity:.8; }
.tnas-alert-error { background:rgba(217,65,65,.12); color:#c33; border:1px solid rgba(217,65,65,.25); }
.tnas-alert-warning { background:rgba(213,145,35,.13); color:#a56b12; border:1px solid rgba(213,145,35,.25); }
.tnas-alert-success { background:rgba(38,162,105,.12); color:#239b61; border:1px solid rgba(38,162,105,.25); }
.tnas-footer { text-align:center; color:var(--textPrimary); font-size:.68em; padding:1.5em .5em; }
@media(max-width:1100px) { .tnas-metrics-grid { grid-template-columns:repeat(2,minmax(0,1fr)); } .tnas-theme-grid { grid-template-columns:repeat(2,minmax(0,1fr)); } }
@media(max-width:736px) { .tnas-overview-grid { grid-template-columns:1fr; } .tnas-heading { align-items:flex-start; } .tnas-heading h2 { font-size:1.35em; } .tnas-local-upload { grid-template-columns:minmax(0,1fr) 3em; } .tnas-local-upload .tnas-progress { grid-column:1 / -1; grid-row:2; } .tnas-table { min-width:42em; } }
@media(max-width:520px) { .tnas-files-link { padding:.45em; } .tnas-files-link span { display:none; } .tnas-live { font-size:.65em; } }
@media(max-width:420px) { .tnas-metrics-grid { grid-template-columns:1fr; } .tnas-summary-numbers { grid-template-columns:1fr; } .tnas-refresh { font-size:.75em; } }
</style>
