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
- **Kepala `1.` (v1.x)**: **Namespace B** (Beatrice, Bianca, Bella, Brenda, Belvina, Bridget)
- **Kepala `2.` (v2.x)**: **Namespace C** (Catrine, Celine, Clara, Chloe, Cordelia, Cassandra)
- **Kepala `3.` (v3.x)**: **Namespace D** (Danielle, Diana, Daphne)

> 📖 **Dokumentasi Lengkap Sub-Versi:** Lihat spesifikasi komprehensif di [docs/versioning.md](file:///d:/Project/Hyera/docs/versioning.md).

| Version | Codename | Core Capabilities & Milestones |
| :--- | :--- | :--- |
| **v0.1.0** *(Current)* | **Agnes** | • **Production Release** on `https://hyera.my.id`.<br>• Proactive Morning Briefing (07:30 WIB cron, Bapenda MCP metrics, GPT-4o).<br>• Personal Assistant with Window Buffer Memory, Inbound Voice Notes (Whisper) & Google Workspace tools (Calendar/Tasks).<br>• Automated SQLite daily backup, Token Cost Guardrails & Evening Wrap-up (20:00 WIB). |
| **v0.2.0** | **Alya** | • Persistent long-term memory (PostgreSQL / Redis) & Context Isolation (Personal vs Kedinasan).<br>• Modular MCP Server Architecture (`mcp-workspace`, `mcp-database`).<br>• Ad-hoc natural language Bapenda database query via chat. |
| **v0.3.0** | **Alana** | • Document Intelligence: Ingestion of financial PDF/Excel files in Telegram.<br>• Instant 3-point executive synthesis, anomaly discrepancy check & automated data masking. |
| **v0.4.0** | **Astrid** | • Executive Schedule Optimization & Meeting Conflict Resolution.<br>• Pre-Meeting Dossier (H-30 min) & Action Delegation buttons. |
| **v0.5.0** | **Aurel** | • Automated official PDF report generator with agency branding.<br>• Multi-channel dispatch (Telegram, Email SMTP, Slack) & Unified Audit Trail. |
| **v1.0.0** | **Beatrice** | • The Autonomous Co-Pilot: Outbound Voice Notes (ElevenLabs/OpenAI TTS) & Telegram Mini App BI dashboard. |
| **v1.4.0** | **Belvina** | • Observability (Langfuse/OpenTelemetry), Token Cost Tracker & Execution Circuit Breakers. |
| **v2.0.0** | **Catrine** | • Multi-Agent Swarm Orchestration (Chief of Staff directing specialized sub-agents). |
| **v2.4.0** | **Cordelia** | • Evaluation Suite, Prompt Regression Testing & Agent Benchmark Suite. |
| **v2.5.0** | **Cassandra** | • 100% Air-Gapped Local Sovereign AI Engine (Ollama/DeepSeek on Ubuntu). |

---

## 📁 Project Architecture

```
d:\Project\Hyera/
├── .env.example              # Sanitized environment template
├── .env                      # Active operational environment file (ignored in git)
├── .gitignore                # Git ignore patterns (.env, n8n-data/*)
├── docker-compose.yml        # Docker compose definition with relative mounts & host gateway
├── README.md                 # Aesthetic project documentation & runbooks
├── n8n-data/                 # Relative bind mount for persistent SQLite DB & credentials
└── workflows/
    ├── morning-briefing.json # Proactive morning briefing workflow (07:30 WIB)
    └── basic-chat.json       # Interactive Telegram conversational workflow
```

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
   ```powershell
   Copy-Item .env.example .env
   # Edit .env with your real Telegram Bot Token and OpenAI API Key
   ```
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
