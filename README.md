# Parkinson's Motor Assessment Dashboard

**스마트워치 센서 기반 정량적 운동 분석 · Clinical Decision Support**

파킨슨병 환자를 진단·평가하는 의사를 위한 Dash + Plotly 기반 interactive 대시보드입니다.
스마트워치(가속도계/자이로스코프) 센서 데이터에서 추출한 movement feature를 정량적으로 시각화하여, 의사가 더 정확하고 일관된 판단을 내릴 수 있도록 지원합니다.

**Live Demo:** [https://pd-dashboard-ten.vercel.app](https://pd-dashboard-ten.vercel.app)

---

## 1. 프로젝트 목표

이 대시보드는 **AI 자동 진단 시스템이 아닙니다.**

의사가 이미 알고 있는 임상적 판단을 **정량적 근거로 뒷받침**하는 도구입니다.

| 기존 평가 방식 | 이 대시보드가 제공하는 것 |
|---|---|
| "떨림이 좀 있는 것 같다" | Tremor power: 0.72 (상위 92 percentile) |
| "리듬이 불규칙한 것 같다" | Rhythm irregularity CV: 0.38 |
| "지난번보다 나빠진 것 같다" | Tremor +15.2%, Amplitude -8.3% (방문 대비) |
| "UPDRS 몇 점으로 할까" | Sensor 기반 추정: 3.4 Finger Tapping → Est. 2.8/4 |

---

## 2. 기술 스택

| 영역 | 도구 |
|---|---|
| Dashboard Framework | **Dash** (by Plotly) |
| Visualization | **Plotly Express** + **Plotly Graph Objects** |
| Backend | Dash callback 기반 Python backend |
| Data Processing | pandas, numpy, scipy |
| Data Storage | **SQLite + DuckDB + CSV/JSON** |
| Metadata DB | **SQLite** (`DB/storage/sqlite/clinical_meta.db`) |
| Analytics DB | **DuckDB** (`DB/storage/duckdb/features.duckdb`) |
| Server | Dash 내장 Flask server |

### Full-Stack 구조

```
┌──────────────────────────────────────────┐
│           Frontend Layer                 │
│  Dash Layout + Plotly Interactive Charts  │
│  dcc.Dropdown, dcc.Tabs, dcc.Graph       │
├──────────────────────────────────────────┤
│           Backend Layer                  │
│  Python Callbacks                        │
│  Feature Engineering (CV, Asymmetry 등)  │
│  UPDRS Score Estimation                  │
│  Normative Z-score 계산                   │
├──────────────────────────────────────────┤
│           Data Layer                     │
│  SQLite: patient/visit/task/label metadata │
│  DuckDB: frame-level video features        │
│  CSV/JSON: ingestion source (PADS/TULIP)   │
│  DB bootstrap: DB/sql + DB/scripts         │
└──────────────────────────────────────────┘
```

---

## 3. 실행 방법

### Live Demo

배포된 대시보드: **https://pd-dashboard-ten.vercel.app**

로컬·팀 재현은 **Docker 빌드(권장)** 또는 Python venv 중 선택하세요.

---

### A. Docker로 빌드 & 실행 (재현용, 권장)

동일한 Python/패키지 환경을 이미지로 고정합니다. `conda base`가 아닌 **`pd-dashboard` 전용 env** (`environment.yml`) 기준입니다.

#### 사전 요구사항

| 항목 | 확인 방법 |
|------|-----------|
| Docker Engine 24+ | `docker --version` |
| Docker Compose v2 | `docker compose version` |
| 저장소 데이터 | `pads_matched/`, `labels_csv_files/`, `visual-consensus-dashboard/data/` 존재 |

#### Step 1. 클론

```bash
git clone https://github.com/sungmoonie/PD-Dashboard.git
cd PD-Dashboard
```

#### Step 2. 환경 변수 (선택)

```bash
cp .env.example .env
# 기본 포트 8050. 변경 시 .env 에서 DASH_PORT=8051 등 설정
```

#### Step 3. 이미지 빌드

```bash
# 방법 1 — Makefile (권장)
make build

# 방법 2 — docker compose 직접
docker compose build
```

첫 빌드는 micromamba로 `environment.yml` 환경을 생성하므로 **5~15분** 걸릴 수 있습니다.  
성공 시 이미지 태그: `pd-dashboard:1.0.0`

#### Step 4. 컨테이너 실행

```bash
make up
# 또는: docker compose up -d
```

브라우저에서 **http://localhost:8050** 접속.

#### Step 5. 동작 확인

```bash
make verify
```

데이터 마운트 + HTTP 헬스체크가 통과하면 정상입니다.

#### 자주 쓰는 명령

| 명령 | 설명 |
|------|------|
| `make build` | Docker 이미지 빌드 |
| `make up` | 빌드 후 백그라운드 실행 |
| `make down` | 컨테이너 중지 |
| `make logs` | 로그 실시간 확인 |
| `make restart` | 컨테이너 재시작 |
| `make shell` | 실행 중 컨테이너 쉘 접속 |
| `make verify` | 데이터 + HTTP 헬스체크 |
| `make ingest` | DB ingestion 파이프라인 (선택) |
| `make clean` | 컨테이너·로컬 이미지·volume 제거 |

#### 코드/환경 변경 후 재빌드

```bash
# environment.yml 또는 Dockerfile 수정 후
make build
make up

# 앱 코드만 변경 시 (requirements 동일)
docker compose up -d --build
```

#### DB ingestion (선택)

대시보드는 CSV/JSON을 직접 읽습니다. SQLite/DuckDB 적재가 필요할 때만:

```bash
make ingest
```

#### Docker 관련 파일

| 파일 | 용도 |
|------|------|
| `Dockerfile` | micromamba + `pd-dashboard` env 이미지 |
| `docker-compose.yml` | dashboard 서비스 + ingest profile |
| `environment.yml` | conda 환경 스펙 (빌드 시 사용) |
| `requirements.txt` | pip runtime pinned |
| `requirements.lock.txt` | dashboard env 전체 lock |
| `.dockerignore` | 이미지에서 대용량 데이터 제외 |
| `docs/RUNBOOK.md` | 상세 운영 가이드 |

---

### B. Python venv로 실행 (가벼운 로컬 개발)

#### 요구 사항

- **Python 3.10** 권장 (`python3 --version`)
- pip
- 저장소 데이터 폴더 (`pads_matched/`, `labels_csv_files/`, `visual-consensus-dashboard/data/`)

#### Step 1~4

```bash
git clone https://github.com/sungmoonie/PD-Dashboard.git
cd PD-Dashboard

python3 -m venv venv
source venv/bin/activate          # Windows: .\venv\Scripts\Activate.ps1

pip install -r requirements.txt

cd visual-consensus-dashboard
python3 app.py
```

성공 시:

```
Dash is running on http://127.0.0.1:8050/
```

#### conda 환경 (로컬 재현)

```bash
conda env create -f environment.yml
conda activate pd-dashboard
cd visual-consensus-dashboard
DASH_HOST=0.0.0.0 python app.py
```

Lock 갱신: `make lock` (`dashboard` conda env 필요)

### Vercel 배포

Vercel에서는 `vercel.json`이 모든 요청을 Dash 앱의 Python serverless entry point로 라우팅합니다.

- Serverless entry point: `visual-consensus-dashboard/api/index.py`
- WSGI callable: `app = dash_app.server`
- `api/index.py`는 `src.*` import와 `data/`, `assets/` 상대경로가 동작하도록 `visual-consensus-dashboard/`를 Python path와 working directory에 맞춥니다.

### 문제 해결 (Troubleshooting)

| 증상 | 원인 | 해결 방법 |
|------|------|----------|
| `docker: command not found` | Docker 미설치 | [Docker Desktop](https://www.docker.com/products/docker-desktop/) 설치 후 재시도 |
| `make build` 실패 (micromamba) | 네트워크/채널 문제 | `docker compose build --no-cache` 재시도 |
| `[verify] MISSING: TULIP mapping` | 데이터 volume 미마운트 | repo 루트에서 실행, `pads_matched/by_tulip/` 존재 확인 |
| `Address already in use (Port 8050)` | 포트 점유 | `.env`에 `DASH_PORT=8051` 설정 후 `make up` |
| `command not found: python` | macOS/Linux 기본 | `python3` 사용 |
| `ModuleNotFoundError` (venv) | 패키지 미설치 | `pip install -r requirements.txt`, venv 활성화 확인 |
| `FileNotFoundError` (pads_matched) | 데이터 없음 | clone 후 데이터 폴더 확인, Docker는 repo 루트에서 `make up` |

---

## 4. 프로젝트 폴더 구조

```
PD-Dashboard/
├── README.md
├── Dockerfile                       ← Docker 이미지 빌드 (micromamba + pd-dashboard env)
├── docker-compose.yml               ← dashboard / ingest 서비스
├── Makefile                         ← make build, make up, make verify ...
├── environment.yml                  ← conda 환경 스펙 (Docker 빌드 + 로컬 재현)
├── requirements.txt                 ← 대시보드 runtime (pinned)
├── requirements.lock.txt            ← dashboard env pip freeze
├── docs/RUNBOOK.md                  ← Docker 빌드·운영 상세 가이드
├── vercel.json                      ← Vercel 라우팅 및 Python runtime 설정
├── docker/
│   ├── entrypoint.sh                ← dashboard / ingest / verify 진입점
│   └── verify_runtime.sh            ← 데이터·헬스체크
│
├── visual-consensus-dashboard/
│   ├── app.py                       ← Dash 앱 실행 + callback 정의
│   ├── api/
│   │   └── index.py                 ← Vercel serverless entry point
│   ├── assets/
│   │   └── style.css                ← 대시보드 스타일
│   ├── data/
│   │   └── video_analysis.json      ← 앱에서 사용하는 video analysis JSON
│   └── src/
│       ├── data_loader.py           ← PADS/TULIP/label 데이터 로드
│       ├── feature_engineering.py   ← 지표 계산 함수
│       ├── figures.py               ← Plotly figure 생성
│       └── layout.py                ← 5-tab 대시보드 레이아웃
│
├── pads_matched/
│   ├── by_tulip/                    ← TULIP별 PADS 환자/설문/시계열/video feature
│   ├── configs/
│   └── scripts/
│
├── labels_csv_files/                ← clinician UPDRS label CSV
│
└── DB/
    ├── README.md                    ← DB bootstrap guide
    ├── sql/                         ← SQLite/DuckDB schema
    ├── scripts/                     ← ingestion scripts
    └── requirements.txt             ← DB bootstrap dependency
```

---

## 5. 사용 데이터셋

### 5.1 PADS (Parkinson's Disease Smartwatch Dataset)

- **출처**: PhysioNet (`parkinsons-disease-smartwatch/1.0.0`)
- **참여자**: 469명 (PD 환자, 감별진단군, 건강대조군)
- **센서**: 양손 Apple Watch Series 4 (가속도계 + 자이로스코프, 100Hz)
- **Motor Task 11가지**: Resting, Arm lifting, Finger touching, Gait 등
- **활용**: 정량적 motor profile 생성, 좌우 비대칭 분석, rhythm/amplitude 분석

### 5.2 TULIP (Three-dimensional Understanding and Learning of Impairments in Parkinson's)

- **출처**: Zenodo (record 14262223)
- **현재 매핑된 대상자**: 12명 (PD 환자 + 건강대조군)
- **영상**: 6대 카메라 멀티뷰 synchronized 영상
- **활용**: Toe tapping / resting 영상 feature, multi-camera video review, 3D keypoint trajectory 확장

### 5.3 현재 앱 데이터 흐름

현재 대시보드는 데모 CSV를 생성하지 않고, 저장소 내 real-data scaffold를 직접 읽습니다.

| 경로 | 역할 |
|---|---|
| `pads_matched/by_tulip/README_mapping.csv` | TULIP ID와 PADS subject ID 매핑 |
| `pads_matched/by_tulip/*/patients/*.json` | 환자 인구통계 및 진단 정보 |
| `pads_matched/by_tulip/*/questionnaire/*.json` | NMS 설문 응답 |
| `pads_matched/by_tulip/*/movement/timeseries/*.txt` | Apple Watch sensor time-series |
| `pads_matched/by_tulip/*/videos_feature/*/Camera*_features.csv` | video-derived feature |
| `pads_matched/by_tulip/*/videos_feature/*/Camera*_joint.csv` | joint/keypoint feature |
| `labels_csv_files/*.csv` | 3명 clinician의 UPDRS label |
| `visual-consensus-dashboard/data/video_analysis.json` | 대시보드용 video analysis JSON |

---

## 6. 대시보드 탭 상세 설명

### 6.1 Patient Overview

**목적**: 선택한 환자의 전반적인 motor/non-motor 상태를 한눈에 파악

**구성 요소**:
- **인구통계/진단 정보**: TULIP ID, PADS ID, 나이, 성별, 손잡이, BMI, disease duration
- **NMS 요약**: questionnaire에서 보고된 non-motor symptoms
- **Motor phenotype summary**: reference proximity, asymmetry, phenotype interpretation
- **Bilateral matrix**: aligned tasks 중심의 좌우 feature 비교
- **Asymmetry group compare**: reference group 대비 비대칭 패턴

**임상 활용**: 진료 시작 시 환자의 전체 상태를 빠르게 파악하는 "첫 화면"

---

### 6.2 Tremor & Rhythm

**목적**: 반복 운동과 안정 시 떨림에서 tremor, rhythm, amplitude 변화를 정량 분석

**시각화**:
- Tremor power bar chart
- Tremor frequency band breakdown
- Spectral fingerprint
- Rhythm ladder / interval variability
- Amplitude decrement
- 좌우 wrist raw time-series

**임상 활용**: "불규칙해 보인다", "점점 작아지는 것 같다", "떨림이 강하다"는 관찰을 숫자와 그래프로 확인

---

### 6.3 Video Analysis

**목적**: TULIP multi-camera 영상과 video-derived feature를 함께 검토

**구성 요소**:
- Toe tapping left/right, resting & hand tremor 영상 선택
- Camera 1-6 선택
- Cloudflare R2 CDN video playback
- Video feature 기반 left/right comparison, interval distribution, tremor spectrogram, symmetry trend

**임상 활용**: 센서 기반 feature와 실제 영상을 같은 화면에서 검토하여 판단 근거를 확인

---

### 6.4 Reference Comparison

**목적**: 선택 환자의 motor feature가 PD/Healthy reference group 중 어느 쪽에 가까운지 비교

**시각화**:
- Proximity gauge
- 2D proximity map
- Task/metric별 selected patient vs group distribution

**핵심 방법**: aligned task feature vector를 z-score normalized distance로 비교하여 PD-like / Healthy-like proximity를 산출

---

### 6.5 Clinical Summary

**목적**: 환자별 주요 소견과 clinician decision workspace를 한 화면에서 정리

**구성 요소**:
- Motor phenotype verdict
- 주요 feature별 PD-like / Healthy-like findings
- Summary radar
- Aligned task feature table
- **Decision Workspace** (우측 패널): UPDRS Motor Assessment 입력, Save/Reset Decision, clinician majority comparison, Export All Decisions (JSON)

**중요**: 이 대시보드는 clinician decision support 도구이며, 최종 scoring과 진단은 임상 소견에 따릅니다.

---

## 7. 핵심 Movement Feature 설명

| Feature | 설명 | 임상 의미 |
|---------|------|----------|
| **Tremor Power** | 가속도 신호의 4-6Hz 대역 파워 | 안정 시/자세 유지 시 떨림 강도 |
| **Amplitude Reduction** | 반복 동작에서 진폭이 점차 감소하는 정도 | Bradykinesia의 핵심 지표 (decrement) |
| **Rhythm Irregularity** | 반복 동작 간격의 변동계수 (CV) | 운동 리듬의 불규칙성 |
| **Left-Right Asymmetry** | 좌우 사지 간 movement feature 차이 | PD의 lateralized impairment |
| **Motion Instability** | 신호의 jerkiness (가속도 미분의 변동) | 움직임의 매끄러움 저하 |

---

## 8. Motor Task 설명

| Task | 설명 | 대응 UPDRS 항목 |
|------|------|----------------|
| **Toe Tapping / Entrainment** | 발가락을 빠르게 반복 두드리기 | 3.7 |
| **Resting / Relaxed** | 안정 시 손 떨림 및 움직임 관찰 | 3.17 |
| **Finger Tapping** | 엄지와 검지를 빠르게 반복 두드리기 | 3.4 |
| **Hand Open/Close** | 손을 빠르게 반복 펴기/쥐기 | 3.5 |
| **Gait** | 일정 거리를 걷기 | 3.10 |
| **Touch Nose** | 손가락으로 코를 반복 터치 | 3.8 (proxy) |

현재 대시보드는 **Toe Tapping (Entrainment)** 과 **Resting (Relaxed)** 를 aligned tasks로 두고 핵심 비교와 요약을 구성합니다. 다른 PADS task는 데이터 로더와 feature extraction 맥락에서 활용될 수 있습니다.

---

## 9. 추후 확장 방향

### DB 연결 고도화
1. **SQLite metadata DB**: `patients`, `visits`, `tasks`, `video_assets`, `clinical_labels` 활용
2. **DuckDB analytics DB**: frame-level video/joint/timeseries feature와 task summary 활용
3. **Serverless production storage**: Vercel runtime에서는 local DB persistence에 의존하지 않고 외부 persistent storage/DB 사용

### 추가 기능
- 환자 간 비교 기능 (두 환자를 나란히 비교)
- PDF 리포트 자동 생성
- 실시간 센서 데이터 스트리밍 연결
- 약물 복용 전/후 비교 (ON/OFF state)

---

