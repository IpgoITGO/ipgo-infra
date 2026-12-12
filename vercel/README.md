# Vercel 단일 프로젝트

저장소(Client·Server·AI·Infra)는 나눠 두고, Vercel에는 프로젝트 **하나**만 둔다.
Infra가 승인한 SHA를 한 폴더로 모아 [Vercel Services](https://vercel.com/docs/services)(베타)로 배포한다.

## 구성

| 경로 | 받는 곳 | 비고 |
|---|---|---|
| `/api/*` | 개발 API `https://ipgo-dev-api.iwhya.kr` | 외부 주소로 전달. Server 서비스로 바꾸기 전까지 유지 |
| 그 외 | `web` 서비스 (`client/`) | Vite 정적 파일, SPA 새로고침은 `index.html` |

Server·AI 서비스와 DB는 아직 넣지 않았다. 추가할 때 `vercel.json`의 `services`와 최상위 `rewrites`를 함께 바꾼다.

## 파일

- `vercel.json`: 서비스·라우팅 정본. Client 저장소의 `vercel.json`은 조립할 때 지운다.
- `assemble.sh <client-sha-40자리> <출력-폴더>`: 해당 SHA만 받아 `client/`에 넣고 `vercel.json`을 복사한다. 짧은 SHA는 거부한다.
- `../.github/workflows/vercel-deploy.yml`: 수동 실행 배포. 저장소 변수 `VERCEL_ORG_ID`·`VERCEL_PROJECT_ID`·`VERCEL_CLI_VERSION`과 비밀값 `VERCEL_TOKEN`이 있어야 실행된다.

## 프로젝트 설정

- Vercel 팀은 개인 계정 팀이다. Node.js 버전은 프로젝트 설정에서 `24.x`로 고정한다. 서비스 빌드에서는 Client의 `engines`가 버전 선택에 쓰이지 않았다(2026-12-12 확인).
- 환경변수: `VITE_TOSS_CLIENT_KEY`(Production). `VITE_ENABLE_MSW`는 빌드 명령에서 `false`로 고정한다.

## 직접 배포

```bash
vercel/assemble.sh <client-sha> /tmp/ipgo-site
cd /tmp/ipgo-site && vercel link --yes --project ipgo && vercel deploy --prod --yes
```

## 되돌리기

Vercel 대시보드나 `vercel rollback`으로 직전 배포를 되살린다. 기존 Client 단독 프로젝트는 이전 전까지 그대로 둔다.
