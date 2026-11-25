# 👑 HYERA (하이라)
### *Hybrid Executive & Routine Assistant* — Pillar 1: Proactive Morning Briefing & Basic Greeting Reply

![n8n](https://img.shields.io/badge/Platform-n8n_Latest-FF6D5A?style=flat-square&logo=n8n)
![Docker Compose](https://img.shields.io/badge/Orchestration-Docker_Compose_v2-2496ED?style=flat-square&logo=docker)
![Model](https://img.shields.io/badge/AI_Engine-GPT--6_Luna-10A37F?style=flat-square&logo=openai)
![Timezone](https://img.shields.io/badge/Timezone-Asia%2FJakarta_(WIB)-orange?style=flat-square)
![Deploy](https://img.shields.io/badge/Deploy-Windows_11_%2F_Ubuntu_Server_24.04-77216F?style=flat-square&logo=ubuntu)

---

## 💡 Philosophy Behind the Name "HYERA"

**HYERA** is engineered as an elite Chief of Staff AI assistant, seamlessly unifying high-stakes executive business intelligence with daily personal operational routines.

### The Acronym
- **H (Hybrid)**: Bridges strategic executive decision intelligence (Bapenda tax revenues, MCP telemetry streams, financial watchlists) with daily personal routine operations (morning briefings, schedule reminders, ad-hoc chat).
- **Y / E (Executive)**: High-signal, noise-free intelligence tailored specifically for high-stakes decision-makers.
- **R (Routine)**: Unfailing automated execution on precise schedules (07:30 WIB daily morning briefing) without requiring human prompting.
- **A (Assistant)**: A responsive, empathetic, and interactive AI partner accessible 24/7 via Telegram.

### Korean Etymology: Hye (혜) & Ra (라)
- **Hye (혜 / 惠 / 慧)**: Signifies *wisdom, intellect, discernment, and grace*. Represents the analytical intelligence core powered by GPT-6 Luna, synthesizing complex multi-source telemetry into sharp, actionable executive takeaways.
- **Ra (라)**: Imparts *warmth, radiance, and approachable charm*. Ensures Hyera is never perceived as a cold corporate machine, but rather as a poised, chic, and supportive confidante communicating in an effortless blend of professional Indonesian and English (Jaksel executive bilingual code-switching).

---

## 🗺️ Product Roadmap & Namespace Governance

Sistem penamaan HYERA mengikuti tata kelola namespace abjad:
- **Kepala `0.` (v0.x)**: **Namespace A** (Agnes, Alya, Alana, Astrid, Aurel)
- **Kepala `1.` (v1.x)**: **Namespace B** (Beatrice, Bianca, Bella, Brenda, Bridget)
- **Kepala `2.` (v2.x)**: **Namespace C** (Catrine, Celine, Clara, Chloe, Cassandra)
- **Kepala `3.` (v3.x)**: **Namespace D** (Danielle, Diana, Daphne)

> 📖 **Dokumentasi Lengkap Sub-Versi:** Lihat spesifikasi komprehensif di [docs/versioning.md](file:///d:/Project/Hyera/docs/versioning.md).

| Version | Codename | Core Capabilities & Milestones |
| :--- | :--- | :--- |
| **v0.1.0** | **Agnes** | • Fully portable containerized n8n deployment with relative bind mounts (`./n8n-data`).<br>• **Workflow 1**: Proactive Morning Briefing (07:30 WIB cron, Bapenda MCP metrics integration via SSE, GPT-6 Luna synthesis, Telegram broadcast).<br>• **Workflow 2**: Basic Conversational Chat (Telegram trigger, strict user whitelist, Hyera persona response).<br>• Zero-downtime portability between Windows and Ubuntu Server 24.04. |
| **v0.2.x** *(Current)* | **Alya** | • Persistent conversational memory (Postgres Chat Memory) & context retention, isolated per domain (`session:{domain}:{chatId}`).<br>• Hybrid domain routing (personal vs kedinasan) placed after Whisper transcription.<br>• Modular tool clustering: 2 sub-workflows (Workspace & Notes, Finance & Market).<br>• Ad-hoc natural language Bapenda database/MCP query via chat.<br>• Week-over-week revenue variance analysis. |
| **v0.3.0** | **Alana** | • Document Intelligence: Ingestion of financial PDF/Excel files in Telegram.<br>• Instant 3-point executive synthesis and anomaly discrepancy check. |
| **v0.4.0** | **Astrid** | • Google / Outlook Calendar synchronization & conflict detector.<br>• Pre-Meeting Dossier (H-30 min) & Evening Executive Wrap-up (20:00 WIB). |
| **v0.5.0** | **Aurel** | • Automated official PDF report generator with agency branding.<br>• Multi-channel dispatch (Telegram, Email SMTP, Slack) & infrastructure health alerts. |
| **v1.0.0** | **Beatrice** | • The Autonomous Co-Pilot: Bidirectional Voice Notes (Whisper STT + ElevenLabs/OpenAI TTS).<br>• Telegram Mini App interactive BI dashboard. |
| **v2.0.0** | **Catrine** | • Multi-Agent Swarm Orchestration (Chief of Staff directing specialized sub-agents).<br>• 100% Air-Gapped Local Sovereign AI Engine (Ollama/DeepSeek on Ubuntu). |

---

## 📁 Project Architecture

```
d:\Project\Hyera/
├── .env                                  # Active operational environment file (ignored in git)
├── .gitignore                            # Git ignore patterns (.env, n8n-data/, backups/, docs/Oauth/)
├── docker-compose.yml                    # Docker compose definition with relative mounts & host gateway
├── README.md                             # Project documentation & runbooks
├── backup_db.sh                          # SQLite backup of n8n-data (7-day retention in ./backups)
├── push_workflows.sh                     # Export workflows from the n8n container, commit & push
├── docs/
│   ├── versioning.md                     # Namespace & semantic versioning roadmap
│   └── alya/README.md                    # v0.2.x Alya architecture & micro-goals blueprint
├── n8n-data/                             # Relative bind mount for persistent SQLite DB & credentials
└── workflows/
    ├── hyera_personal_assistant.json     # Main Telegram agent: text/voice (Whisper), domain router, Postgres memory
    ├── hyera_cluster_workspace_notes.json # Sub-agent: Calendar, Tasks, Gmail, Docs brain dump
    ├── hyera_cluster_finance_market.json # Sub-agent: cashflow & portfolio (Google Sheets)
    ├── hyera_morning_briefing.json       # Proactive morning briefing (07:30 WIB)
    ├── hyera_evening_wrap_up.json        # Evening wrap-up (19:59 WIB)
    ├── hyera_task_nudge.json             # Pending-task nudges (20:30/21:30/22:30, Sun–Thu)
    └── hyera_basic_chat.json             # Legacy v0.1 basic chat (inactive)
```

### AI Engine & Memory
- **LLM**: OpenAI `gpt-6-luna` on every agent and chat node (main agent, both cluster sub-agents, and the scheduled briefings). Voice notes are transcribed with OpenAI Whisper before routing.
- **Conversational memory**: n8n **Postgres Chat Memory** (table `hyera_chat_histories`, 12-message window). The original Alya plan called for Redis; it was replaced by Postgres to support the scale-up roadmap. The Postgres connection is configured as an n8n credential, not in `.env`.

### Environment Variables (`.env`)

| Variable | Description | Example / Default | Required |
| :--- | :--- | :--- | :---: |
| `TELEGRAM_BOT_TOKEN` | Bot API token obtained from @BotFather | `7123456789:AAH...` | Yes |
| `TELEGRAM_CHAT_ID` | Telegram chat ID authorized to interact with Hyera | `123456789` | Yes |
| `OPENAI_API_KEY` | OpenAI API key for LLM intelligence | `sk-proj-...` | Yes |
| `OPENAI_MODEL` | Specific OpenAI model designation | `gpt-6-luna` | Yes |
| `MCP_API_KEY` | Authentication key for `bestrong-bapenda-mcp` | `dev-mcp-key-12345` | Yes |
| `N8N_ENCRYPTION_KEY` | Secret key used by n8n to encrypt stored credentials | `hyera_secret_encryption_key_32chars_min` | Yes |
| `TZ` | Container operating system timezone | `Asia/Jakarta` | Yes |
| `GENERIC_TIMEZONE` | Internal n8n workflow scheduler timezone | `Asia/Jakarta` | Yes |

---

## 🚀 Quickstart: Local Deployment (Windows)

### Prerequisites
- Docker Desktop installed and running with WSL2 backend.
- Git and PowerShell 7+ or Windows PowerShell.

### Steps
1. **Configure Environment**:
   Create a `.env` file in the project root containing the variables listed in the table above (Telegram Bot Token, OpenAI API Key, etc.).
2. **Start Docker Desktop Engine** (if not already running):
   ```powershell
   Start-Process "C:\Program Files\Docker\Docker\Docker Desktop.exe"
   ```
3. **Launch the Container Stack**:
   ```powershell
   docker compose up -d
   ```
4. **Access the n8n Visual Editor**:
   Navigate to [http://localhost:5678](http://localhost:5678) in your web browser.

---

## 📦 Migration Guide: Ubuntu Server 24.04 (Plug-and-Play)

Hyera utilizes relative volume bind mounts (`./n8n-data:/home/node/.n8n`) rather than Docker named volumes. All workflow executions, SQLite databases, encryption keys, and credentials reside directly inside `./n8n-data`, enabling seamless transfer across machines.

### Step 1: Stop Local Instance Gracefully
```bash
docker compose down
```
*(This guarantees that SQLite flushes all write-ahead logs to disk cleanly).*

### Step 2: Transfer Directory to Ubuntu Server
```bash
# Using rsync (recommended):
rsync -avz --exclude '.git' ./ user@ubuntu-server:/home/user/hyera/

# Or using scp:
scp -r . user@ubuntu-server:/home/user/hyera/
```

### Step 3: Set Essential POSIX Permissions
> ⚠️ **CRITICAL LINUX REQUIREMENT**: In the official n8n Docker image, the service runs as the unprivileged user `node` (`UID 1000`, `GID 1000`). If file permissions are not updated, n8n will fail with `EACCES: permission denied, open '/home/node/.n8n/database.sqlite'`.

On the Ubuntu Server, run:
```bash
cd /home/user/hyera
sudo chown -R 1000:1000 ./n8n-data
sudo chmod -R 700 ./n8n-data
```

### Step 4: Open Firewall & Launch
```bash
sudo ufw allow 5678/tcp comment 'Hyera n8n'
docker compose up -d
```

### Step 5: Verify Deployment
```bash
docker compose ps
docker compose logs -f n8n
```
Expected output:
- Service status: `Up (healthy)` or `Up`
- Log indicates: `Timezone: Asia/Jakarta`
- UI accessible at: `http://<your-server-ip>:5678/`
