# PD-Dashboard Runbook

재현 가능한 실행 가이드. Docker(권장) 또는 conda/venv 로컬 실행.

---

## 1. 사전 요구사항

| 항목 | Docker | 로컬 conda |
|------|--------|------------|
| Docker Engine 24+ | ✅ | — |
| docker compose v2 | ✅ | — |
| micromamba / conda | — | ✅ (선택) |
| Python 3.10 | — | ✅ |

**데이터 (repo에 포함 또는 clone 후 확인):**

- `pads_matched/by_tulip/` — 환자 JSON, movement, videos_feature
- `labels_csv_files/` — UPDRS 라벨 CSV
- `visual-consensus-dashboard/data/video_analysis.json`

영상(mp4)은 Cloudflare R2 CDN에서 스트리밍. 로컬 mp4 불필요.

---

## 2. Docker 빌드 & 실행 (권장)

### 2.1 전체 절차 (처음 한 번)

```bash
# 1) 저장소
git clone https://github.com/sungmoonie/PD-Dashboard.git
cd PD-Dashboard

# 2) (선택) 포트·debug 설정
cp .env.example .env

# 3) 이미지 빌드 — environment.yml → micromamba env → pd-dashboard:1.0.0
make build
# 동일: docker compose build

# 4) 실행
make up
# 동일: docker compose up -d

# 5) 확인
make verify
```

브라우저: **http://localhost:8050**

> **첫 빌드**는 conda 패키지 다운로드로 5~15분 소요될 수 있습니다.  
> **이후 빌드**는 Docker layer cache로 훨씬 빠릅니다.

### 2.2 빌드만 따로 (실행 없이)

```bash
docker compose build
# 캐시 무시 전체 재빌드:
docker compose build --no-cache
```

### 2.3 실행 / 중지 / 재시작

```bash
make up          # 빌드 + 백그라운드 실행
make down        # 중지
make restart     # 재시작
make logs        # 로그 tail
make shell       # 컨테이너 bash
```

### 2.4 코드 변경 후

| 변경 내용 | 명령 |
|-----------|------|
| `app.py`, `src/*` 만 수정 | `docker compose up -d --build` |
| `environment.yml` 수정 | `make build && make up` |
| `Dockerfile` 수정 | `docker compose build --no-cache && make up` |

### 2.5 동작 확인

```bash
make verify
```

수동 확인:

```bash
curl -f http://localhost:8050/
docker compose ps
docker compose logs dashboard --tail 50
```

### 2.6 완전 초기화

```bash
make clean    # 컨테이너 + 로컬 이미지 + volume 삭제
make build
make up
```

### DB ingestion (선택)

대시보드는 현재 CSV/JSON을 직접 읽습니다. SQLite/DuckDB 파이프라인은 선택 사항.

```bash
make ingest
```

결과: `DB/storage/` (Docker volume `pd-dashboard-db-storage`)

---

## 3. 로컬 conda 환경

`conda base`가 아닌 **`pd-dashboard` 전용 env** 사용.

```bash
# micromamba (빠름)
micromamba env create -f environment.yml
micromamba activate pd-dashboard

# 또는 conda
conda env create -f environment.yml
conda activate pd-dashboard

cd visual-consensus-dashboard
DASH_HOST=0.0.0.0 DASH_DEBUG=false python app.py
```

---

## 4. 로컬 venv (가벼운 대안)

```bash
make pip-env
source .venv/bin/activate
cd visual-consensus-dashboard
python app.py
```

---

## 5. 환경 잠금 (lock) 갱신

`dashboard` conda env 기준으로 lock 재생성:

```bash
make lock
```

생성 파일:

| 파일 | 용도 |
|------|------|
| `environment.yml` | conda/micromamba 스펙 (Docker 빌드) |
| `requirements.txt` | 최소 runtime pinned (pip/venv) |
| `requirements.lock.txt` | dashboard env 전체 pip freeze |
| `requirements.db.txt` | DB ingest 추가 dep |

---

## 6. Docker 이미지 구조

```
Image: pd-dashboard:1.0.0
├── micromamba + pd-dashboard env (Python 3.10)
├── Application code (/app)
└── Volumes (런타임 마운트):
    ├── pads_matched/          (ro)
    ├── labels_csv_files/      (ro)
    ├── visual-consensus-dashboard/data/  (ro)
    └── DB/storage/            (rw volume)
```

`.dockerignore`로 대용량 joint CSV, 불필요 TULIP videos_feature, mp4 제외.

---

## 7. 환경 변수

| 변수 | 기본값 | 설명 |
|------|--------|------|
| `DASH_HOST` | `127.0.0.1` (로컬) / `0.0.0.0` (Docker) | 바인드 주소 |
| `DASH_PORT` | `8050` | 포트 |
| `DASH_DEBUG` | `false` | Dash debug 모드 |

---

## 8. 트러블슈팅

### `docker: command not found`

Docker Desktop(또는 Docker Engine) 설치 후 터미널 재시작.

### `make build` / micromamba 실패

```bash
docker compose build --no-cache 2>&1 | tee build.log
```

네트워크·프록시 환경이면 `environment.yml`의 `conda-forge` 채널 접근 확인.

### `verify` 실패 — 데이터 없음

```
[verify] MISSING: TULIP mapping
```

→ `pads_matched/by_tulip/README_mapping.csv` 확인. **반드시 repo 루트**에서 `make up` 실행 (volume 경로 `./pads_matched` 기준).

### 포트 충돌

`.env`에서 `DASH_PORT=8051` 등으로 변경 후 `make up`.

### 컨테이너는 떴는데 페이지 안 열림

```bash
make logs
# "Starting Dash on 0.0.0.0:8050" 메시지 확인
docker compose exec dashboard /app/docker/verify_runtime.sh health
```

### Vercel 배포 vs Docker

| | Vercel | Docker |
|---|--------|--------|
| 용도 | 공개 데모 | 팀 내부 재현 |
| 데이터 | `.vercelignore`로 경량화 | volume 마운트 |
| URL | pd-dashboard-ten.vercel.app | localhost:8050 |

---

## 9. 릴리스 태깅 (팀 운영)

```bash
docker build -t pd-dashboard:1.0.0 .
docker tag pd-dashboard:1.0.0 pd-dashboard:$(date +%Y%m%d)
```

`environment.yml` + image digest + `requirements.lock.txt`를 release note에 함께 기록.

---

## 10. 관련 파일

| 경로 | 설명 |
|------|------|
| `Dockerfile` | micromamba 기반 이미지 |
| `docker-compose.yml` | dashboard + ingest profile |
| `docker/entrypoint.sh` | dashboard / ingest / verify |
| `docker/verify_runtime.sh` | 데이터·헬스체크 |
| `Makefile` | 단축 명령 |
| `.env.example` | 환경 변수 템플릿 |
