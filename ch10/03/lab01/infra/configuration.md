# infra 구성

```
infra/
├─ bootstrap/   # Terraform을 쓰기 위한 사전 준비 (state 버킷)
├─ global/      # 계정 전체에 하나만 있으면 되는 리소스 (GitHub OIDC · IAM Role)
└─ core/        # 실제 서비스 인프라 (VPC · IGW)
```

## 폴더별 역할

| 폴더 | 만드는 리소스 | state 위치 | 비고 |
| --- | --- | --- | --- |
| `bootstrap` | S3 버킷 `tf-core-tfstate-jindoring` (버전 관리, 퍼블릭 차단) | 로컬 (backend 없음) | 다른 폴더의 state를 담을 버킷이라 자기 자신은 S3 backend를 쓸 수 없다. `prevent_destroy`로 삭제 방지 |
| `global` | GitHub Actions용 IAM OIDC Provider, OIDC로 Assume하는 IAM Role | S3 (`oidc/terraform.tfstate`) | 환경(dev/prod)과 무관하게 계정에 하나. GitHub 저장소가 AWS 키 없이 이 Role로 배포한다 |
| `core` | VPC, Internet Gateway | S3 (`10.03/lab01/infra/terraform.tfstate`) | 서비스 인프라. `.tflint.hcl`로 코드 품질 검사 (terraform · aws 룰셋) |

## 파일 구성 (각 폴더 공통)

| 파일 | 내용 |
| --- | --- |
| `providers.tf` | Terraform · provider 버전, backend, default_tags |
| `locals.tf` | 이름 규칙(namespace)과 리소스 설정 값 |
| `main.tf` | 리소스 정의 |
| `outputs.tf` | 다른 곳에서 쓸 값 (VPC ID, Role ARN) |
| `datasources.tf` | 기존 AWS 리소스 조회 (global: `AdministratorAccess` 정책) |

## 적용 순서

```
bootstrap → global → core
```

1. `bootstrap`: state 버킷이 있어야 나머지 폴더가 `init`할 수 있다
2. `global`: CI/CD(GitHub Actions)가 사용할 OIDC Role 생성
3. `core`: 서비스 인프라. 이후 변경은 GitHub Actions에서 OIDC Role로 적용
