# Vercel 단일 프로젝트

저장소(Client·Server·AI·Infra)는 나눠 두고, Vercel에는 프로젝트 **하나**만 둔다.
Infra가 승인한 SHA를 한 폴더로 모아 [Vercel Services](https://vercel.com/docs/services)(베타)로 배포한다.

## 구성

| 경로 | 받는 곳 | 비고 |
|---|---|---|
| `/api/*`, `/actuator/health` | `server` 서비스 (`server/`, 컨테이너) | Server 저장소 `Dockerfile`을 Vercel이 빌드 |
| 그 외 | `web` 서비스 (`client/`) | Vite 정적 파일, SPA 새로고침은 `index.html` |

- 함수 지역은 `sin1`(싱가포르). DB(Neon)와 같은 지역에 둔다.
- DB는 Vercel 마켓플레이스 Neon 무료 리소스 `ipgo-dev-db`(`sin1`)를 Production에 연결했다.
- AI 서비스는 아직 없다. 그래서 Server의 계산 엔진·큐(`IPGO_ENGINE_ENABLED`)는 꺼 두었고, 업로드는 접수까지만 된다.

## 파일

- `vercel.json`: 서비스·라우팅 정본. Client 저장소의 `vercel.json`은 조립할 때 지운다.
- `assemble.sh <client-sha> <server-sha> <출력-폴더>`: 40자리 SHA만 받아 `client/`·`server/`에 넣고 `vercel.json`을 복사한다.
- `../.github/workflows/vercel-deploy.yml`: 수동 실행 배포. 저장소 변수 `VERCEL_ORG_ID`·`VERCEL_PROJECT_ID`·`VERCEL_CLI_VERSION`과 비밀값 `VERCEL_TOKEN`이 있어야 실행된다.

## 프로젝트 설정

- Node.js는 프로젝트 설정에서 `24.x`로 고정한다. 서비스 빌드에서는 Client의 `engines`가 버전 선택에 쓰이지 않았다(2026-12-12 확인).
- 환경변수(Production)는 Vercel에만 둔다. 이름만 적는다.
  - 화면: `VITE_TOSS_CLIENT_KEY`. `VITE_ENABLE_MSW`는 빌드 명령에서 `false`로 고정한다.
  - Server: `PORT=8080`, `SPRING_DATASOURCE_URL`·`_USERNAME`(`ipgo_server`)·`_PASSWORD`, `SPRING_FLYWAY_ENABLED=false`, `SPRING_JPA_HIBERNATE_DDL_AUTO=validate`, `IPGO_JWT_SECRET`(32바이트 이상 표준 Base64), `IPGO_UPLOAD_STORAGE=database`, `IPGO_ENGINE_ENABLED=false`, `IPGO_ENGINE_TRANSPORT_ENABLED=false`, 메일 health·인사이트·결제 끔, `JAVA_TOOL_OPTIONS`.
  - Neon 연동이 `DATABASE_URL` 등과 `AWS_*`(Neon 객체 저장소용)를 자동으로 넣는다.

## DB 준비 (처음 한 번)

Server 저장소의 `Dockerfile.database`로 만든 이미지를 Neon 관리자 계정으로 실행한다. `PGSSLMODE=require`를 함께 준다.

```bash
docker run --rm --env-file <관리자·역할 비밀번호 env> <database-task 이미지> bootstrap
docker run --rm --env-file <ipgo_migrator env> <database-task 이미지> migrate
docker run --rm --env-file <검증 env> <database-task 이미지> verify
```

## 직접 배포

```bash
vercel/assemble.sh <client-sha> <server-sha> /tmp/ipgo-site
cd /tmp/ipgo-site && vercel link --yes --project ipgo && vercel deploy --prod --yes
```

## 알려진 제약

- 요청이 없으면 Server 컨테이너가 내려간다. 다시 켜지는 첫 요청은 약 20초 이상 걸린다(2026-12-12 측정).
- 요청 본문은 기본 4.5MB까지다. Server 업로드 한도(10MB)와의 차이는 Server #274에서 다룬다.

## 되돌리기

Vercel 대시보드나 `vercel rollback`으로 직전 배포를 되살린다. 기존 Client 단독 프로젝트는 이전 전까지 그대로 둔다.
