/*
 * STORAGE — Lifecycle dos buckets de sessões de consulta
 *
 * Contexto: issue vet-ai-cloud-foundation#1.
 * Decisão do PH (06/12/2026): retenção em camadas — 90d Nearline,
 * 180d Coldline, e Delete apenas dos chunks de áudio processados
 * (`consultations/<id>/recordings/processed/*.flac`) com mais de 7 dias.
 * Gravações ORIGINAIS nunca são deletadas.
 *
 * Semântica GCS: `age = N` casa objetos com MAIS de N dias.
 *
 * Os 3 buckets já existem (medidos em 06/12/2026) — os `import` blocks abaixo
 * trazem cada um para o state sem recriar. Metadados declarados conforme o
 * estado REAL lido da API (IAM configuration incl.) para o plan não acusar
 * drift nem forçar replacement. `softDeletePolicy` (7d) não é gerenciável no
 * provider google ~> 4.80 — omitido. Providers alias por projeto porque o
 * import de bucket resolve o `project` pelo provider config (namespace global).
 */

provider "google" {
  alias   = "prod"
  project = var.prod_project_id
  region  = var.default_region
}

provider "google" {
  alias   = "dev"
  project = var.dev_project_id
  region  = var.default_region
}

# -------------------------------------------------------------------
# 1. Produção — iniapet-producao
# -------------------------------------------------------------------
import {
  to = google_storage_bucket.prod_consultation_sessions
  id = "iniapet-prod-consultation-sessions"
}

resource "google_storage_bucket" "prod_consultation_sessions" {
  provider = google.prod

  project                     = var.prod_project_id
  name                        = "iniapet-prod-consultation-sessions"
  storage_class               = "STANDARD"
  location                    = "US-CENTRAL1"
  force_destroy               = false
  requester_pays              = false
  default_event_based_hold    = false
  uniform_bucket_level_access = true
  public_access_prevention    = "inherited"

  cors {
    origin          = ["https://qa-iniapet.web.app", "https://qa-iniapet.firebaseapp.com", "https://iniapet-producao.web.app", "https://iniapet-producao.firebaseapp.com", "https://inia.pet"]
    method          = ["GET", "HEAD", "PUT", "POST", "DELETE", "OPTIONS"]
    response_header = ["Content-Type", "Content-Range", "Content-Length", "Content-Disposition", "ETag", "Accept-Ranges", "X-Goog-Resumable", "Range"]
    max_age_seconds = 3600
  }

  lifecycle_rule {
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }

    condition {
      age = 90
    }
  }

  lifecycle_rule {
    action {
      type          = "SetStorageClass"
      storage_class = "COLDLINE"
    }

    condition {
      age = 180
    }
  }

  lifecycle_rule {
    action {
      type = "Delete"
    }

    condition {
      age            = 7
      matches_prefix = ["consultations/"]
      matches_suffix = [".flac"]
    }
  }
}

# -------------------------------------------------------------------
# 2. Dev principal — vetsia-829e0
# -------------------------------------------------------------------
import {
  to = google_storage_bucket.dev_consultation_sessions
  id = "iniapet-dev-consultation-sessions"
}

resource "google_storage_bucket" "dev_consultation_sessions" {
  provider = google.dev

  project                     = var.dev_project_id
  name                        = "iniapet-dev-consultation-sessions"
  storage_class               = "STANDARD"
  location                    = "US-CENTRAL1"
  force_destroy               = false
  requester_pays              = false
  default_event_based_hold    = false
  uniform_bucket_level_access = true
  public_access_prevention    = "inherited"

  cors {
    origin          = ["http://localhost:5173", "http://localhost:3000", "http://127.0.0.1:5173", "https://vetsia-829e0.web.app", "https://vetsia-829e0.firebaseapp.com", "https://dev-iniapet.web.app", "https://dev-iniapet.firebaseapp.com"]
    method          = ["GET", "HEAD", "PUT", "POST", "DELETE", "OPTIONS"]
    response_header = ["Content-Type", "Content-Range", "Content-Length", "Content-Disposition", "ETag", "Accept-Ranges", "X-Goog-Resumable", "Range"]
    max_age_seconds = 3600
  }

  lifecycle_rule {
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }

    condition {
      age = 90
    }
  }

  lifecycle_rule {
    action {
      type          = "SetStorageClass"
      storage_class = "COLDLINE"
    }

    condition {
      age = 180
    }
  }

  lifecycle_rule {
    action {
      type = "Delete"
    }

    condition {
      age            = 7
      matches_prefix = ["consultations/"]
      matches_suffix = [".flac"]
    }
  }
}

# -------------------------------------------------------------------
# 3. Bucket legado de dev (South America) — vetsia-829e0
# -------------------------------------------------------------------
import {
  to = google_storage_bucket.consultation_sessions
  id = "consultation-sessions"
}

resource "google_storage_bucket" "consultation_sessions" {
  provider = google.dev

  project                     = var.dev_project_id
  name                        = "consultation-sessions"
  storage_class               = "STANDARD"
  location                    = "SOUTHAMERICA-EAST1"
  force_destroy               = false
  requester_pays              = false
  default_event_based_hold    = false
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  # Label existente no bucket — sem declarar, o plan acusa drift.
  labels = {
    env = "development"
  }

  # Retenção de 7 dias JÁ EXISTENTE no bucket (não locked) — declarada para
  # evitar drift; é compatível com a regra Delete (chunks saem com >= 7d).
  retention_policy {
    retention_period = 604800
    is_locked        = false
  }

  lifecycle_rule {
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }

    condition {
      age = 90
    }
  }

  lifecycle_rule {
    action {
      type          = "SetStorageClass"
      storage_class = "COLDLINE"
    }

    condition {
      age = 180
    }
  }

  lifecycle_rule {
    action {
      type = "Delete"
    }

    condition {
      age            = 7
      matches_prefix = ["consultations/"]
      matches_suffix = [".flac"]
    }
  }
}
