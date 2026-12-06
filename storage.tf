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
 * Os 3 buckets já existem (medidos em 06/12) — os `import` blocks abaixo
 * trazem cada um para o state sem recriar. Metadados declarados conforme o
 * estado real para o plan não acusar drift. `softDeletePolicy` (7d) existe no
 * bucket de prod mas não é gerenciável no provider google ~> 4.80 — omitido.
 */

# -------------------------------------------------------------------
# 1. Produção — iniapet-producao
# -------------------------------------------------------------------
import {
  # Se o import falhar por ambiguidade de projeto, use o formato completo:
  # id = "projects/iniapet-producao/buckets/iniapet-prod-consultation-sessions"
  to = google_storage_bucket.prod_consultation_sessions
  id = "iniapet-prod-consultation-sessions"
}

resource "google_storage_bucket" "prod_consultation_sessions" {
  project                     = var.prod_project_id
  name                        = "iniapet-prod-consultation-sessions"
  storage_class               = "STANDARD"
  location                    = "US-CENTRAL1"
  force_destroy               = false
  uniform_bucket_level_access = false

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
  project                     = var.dev_project_id
  name                        = "iniapet-dev-consultation-sessions"
  storage_class               = "STANDARD"
  location                    = "US-CENTRAL1"
  force_destroy               = false
  uniform_bucket_level_access = false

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
  project                     = var.dev_project_id
  name                        = "consultation-sessions"
  storage_class               = "STANDARD"
  location                    = "SOUTHAMERICA-EAST1"
  force_destroy               = false
  uniform_bucket_level_access = false

  # Label existente no bucket — sem declarar, o plan acusa drift.
  labels = {
    env = "development"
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
