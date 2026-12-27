#!/usr/bin/env python3
"""Apply TurbNas-only overlays to the pinned File Browser source tree."""
from pathlib import Path
import shutil
import sys

if len(sys.argv) != 2:
    raise SystemExit("Uso: apply.py <diretorio-do-filebrowser>")

root = Path(sys.argv[1]).resolve()
required = [
    root / "http/http.go",
    root / "http/auth.go",
    root / "frontend/src/router/index.ts",
    root / "frontend/src/components/Sidebar.vue",
]
missing = [str(path) for path in required if not path.is_file()]
if missing:
    raise SystemExit("Fonte File Browser inesperada; arquivos ausentes: " + ", ".join(missing))

def replace_once(relative, old, new):
    path = root / relative
    source = path.read_text(encoding="utf-8")
    count = source.count(old)
    if count != 1:
        raise SystemExit(f"Patch interrompido: esperado 1 marcador em {relative}, encontrado {count}.")
    path.write_text(source.replace(old, new, 1), encoding="utf-8")

def copy_overlay(relative):
    source = Path(__file__).parent / "filebrowser" / relative
    target = root / relative
    if not source.is_file():
        raise SystemExit(f"Overlay ausente: {source}")
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, target)

# New server-side API, compiled into the File Browser HTTP package.
copy_overlay("http/turbnas_dashboard.go")

replace_once(
    "http/http.go",
    '\tapi.Handle("/settings", monkey(settingsGetHandler, "")).Methods("GET")\n'
    '\tapi.Handle("/settings", monkey(settingsPutHandler, "")).Methods("PUT")\n',
    '\tapi.Handle("/settings", monkey(settingsGetHandler, "")).Methods("GET")\n'
    '\tapi.Handle("/settings", monkey(settingsPutHandler, "")).Methods("PUT")\n'
    '\n\tturbnas := api.PathPrefix("/turbnas").Subrouter()\n'
    '\tturbnas.Handle("/metrics", monkey(withAdmin(turbNasMetricsHandler), "")).Methods("GET")\n'
    '\tturbnas.Handle("/devices", monkey(withAdmin(turbNasDevicesHandler), "")).Methods("GET")\n'
    '\tturbnas.Handle("/transfers", monkey(withAdmin(turbNasTransfersHandler), "")).Methods("GET")\n'
    '\tturbnas.Handle("/settings", monkey(withAdmin(turbNasConfigGetHandler), "")).Methods("GET")\n'
    '\tturbnas.Handle("/settings", monkey(withAdmin(turbNasConfigPutHandler), "")).Methods("PUT")\n'
)

replace_once(
    "http/auth.go",
    '\t\td.user, err = d.store.Users.Get(d.server.Root, d.server.FollowExternalSymlinks, tk.User.ID)\n'
    '\t\tif err != nil {\n'
    '\t\t\treturn http.StatusInternalServerError, err\n'
    '\t\t}\n\n'
    '\t\tcanonicalizeRequestPath(r)\n'
    '\t\treturn fn(w, r, d)\n',
    '\t\td.user, err = d.store.Users.Get(d.server.Root, d.server.FollowExternalSymlinks, tk.User.ID)\n'
    '\t\tif err != nil {\n'
    '\t\t\treturn http.StatusInternalServerError, err\n'
    '\t\t}\n\n'
    '\t\trecordTurbNasDevice(r, d.user.Username)\n'
    '\t\ttransfer := beginTurbNasTransfer(r, d.user.Username)\n'
    '\t\tif transfer == nil {\n'
    '\t\t\tcanonicalizeRequestPath(r)\n'
    '\t\t\treturn fn(w, r, d)\n'
    '\t\t}\n'
    '\t\tif transfer.Direction == "upload" && r.Body != nil {\n'
    '\t\t\tr.Body = &turbNasCountingBody{body: r.Body, transfer: transfer}\n'
    '\t\t}\n'
    '\t\ttrackedWriter := &turbNasResponseWriter{ResponseWriter: w, transfer: transfer}\n'
    '\t\tcanonicalizeRequestPath(r)\n'
    '\t\tstatus, requestErr := fn(trackedWriter, r, d)\n'
    '\t\tfinalStatus := trackedWriter.status\n'
    '\t\tif finalStatus == 0 {\n'
    '\t\t\tfinalStatus = status\n'
    '\t\t}\n'
    '\t\tfinishTurbNasTransfer(transfer, finalStatus, requestErr)\n'
    '\t\treturn status, requestErr\n'
)

copy_overlay("frontend/src/views/TurbNasDashboard.vue")

replace_once(
    "frontend/src/router/index.ts",
    'import Files from "@/views/Files.vue";\n',
    'import Files from "@/views/Files.vue";\n'
    'import TurbNasDashboard from "@/views/TurbNasDashboard.vue";\n'
)
replace_once(
    "frontend/src/router/index.ts",
    'const titles = {\n',
    'const titles = {\n'
    '  TurbNasDashboard: "TurbNas Dashboard",\n'
)
replace_once(
    "frontend/src/router/index.ts",
    'const routes = [\n',
    'const routes = [\n'
    '  {\n'
    '    path: "/dashboard",\n'
    '    component: Layout,\n'
    '    meta: { requiresAuth: true, requiresAdmin: true },\n'
    '    children: [{ path: "", name: "TurbNasDashboard", component: TurbNasDashboard }],\n'
    '  },\n'
)
replace_once(
    "frontend/src/router/index.ts",
    '      if (authStore.user === null || !authStore.user.perm.admin) {\n'
    '        return { path: "/403" };\n'
    '      }',
    '      if (authStore.user === null || !authStore.user.perm.admin) {\n'
    '        return { path: to.name === "TurbNasDashboard" ? "/files/" : "/403" };\n'
    '      }'
)
replace_once(
    "frontend/src/router/index.ts",
    '  if (to.path.endsWith("/login") && authStore.isLoggedIn) {\n'
    '    return { path: "/files/" };\n'
    '  }',
    '  if (to.path.endsWith("/login") && authStore.isLoggedIn) {\n'
    '    return { path: authStore.user?.perm.admin ? "/dashboard" : "/files/" };\n'
    '  }'
)
replace_once(
    "frontend/src/router/index.ts",
    '      if (!catchAll || (Array.isArray(catchAll) && catchAll.length === 0)) return "/dashboard";',
    '      if (!catchAll) return "/dashboard";'
)

replace_once(
    "frontend/src/components/Sidebar.vue",
    '      <button\n        class="action"\n        @click="toRoot"',
    '      <router-link\n'
    '        v-if="user.perm.admin"\n'
    '        to="/dashboard"\n'
    '        class="action"\n'
    '        aria-label="Dashboard"\n'
    '        title="Dashboard"\n'
    '      >\n'
    '        <i class="material-icons">space_dashboard</i>\n'
    '        <span>Dashboard</span>\n'
    '      </router-link>\n'
    '      <button\n'
    '        class="action"\n'
    '        @click="toRoot"'
)

replace_once(
    "frontend/src/types/user.d.ts",
    'type UserTheme = "light" | "dark" | "";',
    'type UserTheme = "light" | "dark" | "retro80" | "retro90" | "";'
)

replace_once(
    "frontend/src/utils/theme.ts",
    'export const getTheme = (): UserTheme => {\n'
    '  return (document.documentElement.className as UserTheme) || theme;\n'
    '};\n\n'
    'export const setTheme = (theme: UserTheme) => {\n'
    '  const html = document.documentElement;\n'
    '  if (!theme) {\n'
    '    html.className = getMediaPreference();\n'
    '  } else {\n'
    '    html.className = theme;\n'
    '  }\n'
    '};',
    'export const getTheme = (): UserTheme => {\n'
    '  const saved = window.localStorage.getItem("turbnas-theme");\n'
    '  if (saved === "light" || saved === "dark" || saved === "retro80" || saved === "retro90") {\n'
    '    return saved;\n'
    '  }\n'
    '  return (document.documentElement.className as UserTheme) || theme;\n'
    '};\n\n'
    'export const setTheme = (theme: UserTheme) => {\n'
    '  const html = document.documentElement;\n'
    '  if (!theme) {\n'
    '    html.className = getMediaPreference();\n'
    '    window.localStorage.removeItem("turbnas-theme");\n'
    '  } else {\n'
    '    html.className = theme;\n'
    '    window.localStorage.setItem("turbnas-theme", theme);\n'
    '  }\n'
    '};'
)

print("Overlay TurbNas aplicado à fonte File Browser.")
