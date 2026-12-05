# cloud-iac

## Azure architecture

a general architectural view

```mermaid
flowchart LR
    Internet((Internet)) --> PIP[Standard public IP]
    PIP --> LB[Standard Load Balancer<br/>TCP 80]

    subgraph RG[Resource group: shopify-ms<br/>East US]
        subgraph VNet[Virtual network: 10.0.0.0/16]
            subgraph WebSubnet[Public subnet: 10.0.1.0/24]
                WebVM[E-commerce Linux VM<br/>NIC in LB backend pool]
            end
            subgraph AppSubnet[Private subnet: 10.0.2.0/24]
                SalesVM[Sales Linux VM]
            end
            subgraph RedisSubnet[Redis private-endpoint subnet: 10.0.3.0/24]
                RedisPE[Redis private endpoint]
            end
            subgraph AcrSubnet[ACR private-endpoint subnet: 10.0.4.0/24]
                AcrPE[ACR private endpoint]
            end
            subgraph DbSubnet[PostgreSQL delegated subnet: 10.0.5.0/24]
                PostgreSQL[PostgreSQL Flexible Server<br/>sales-db]
            end
        end

        Redis[Azure Cache for Redis<br/>Standard, TLS only, public access disabled]
        ACR[Azure Container Registry<br/>Premium, public access disabled]
        KeyVault[Azure Key Vault<br/>ACR customer-managed key]
        Identity[User-assigned identity<br/>ACR encryption]
        RedisDNS[Private DNS<br/>privatelink.redis.cache.windows.net]
        AcrDNS[Private DNS<br/>privatelink.azurecr.io]
        PgDNS[Private DNS<br/>privatelink.postgres.database.azure.com]
    end

    LB --> WebVM
    SalesVM -->|PostgreSQL / 5432| PostgreSQL
    SalesVM -->|TLS / 6380| RedisPE
    RedisPE --> Redis
    WebVM -.->|Private route exists; image pull not configured| AcrPE
    SalesVM -.->|Private route exists; image pull not configured| AcrPE
    AcrPE --> ACR
    ACR -->|CMK| KeyVault
    Identity -->|Encryption access| KeyVault
    RedisDNS --- VNet
    AcrDNS --- VNet
    PgDNS --- VNet
```

### Notes

- The public IP fronts the load balancer; the web VM NIC has no direct public IP.
- PostgreSQL uses its delegated subnet and private DNS. The app subnet remains
  separate so the sales VM is not placed in a PostgreSQL-only delegated subnet.
- Redis and ACR are private-only and have private endpoints plus VNet-linked
  private DNS zones.
- Set globally unique `acr_registry_name` and `acr_key_vault_name` values, and
  provide `postgres_administrator_password` securely when planning/applying.

## AWS architecture

The AWS deployment runs a frontend and backend in Amazon ECS on AWS Fargate.
The frontend is the only application tier exposed to the internet. The backend,
PostgreSQL database, and Redis cache stay on private networks.

```mermaid
flowchart TB
    User((User)) -->|HTTP :80| PublicALB

    subgraph AWS[AWS eu-north-1]
        subgraph VPC[VPC 10.0.0.0/16 across eu-north-1a and eu-north-1b]
            IGW[Internet Gateway]
            NAT[NAT Gateway in a public subnet]

            subgraph Public[Public subnets]
                PublicALB[Internet-facing frontend ALB]
            end

            subgraph App[Private application subnets]
                Frontend[ECS Fargate frontend tasks]
                InternalALB[Internal backend ALB]
                Backend[ECS Fargate backend tasks]
            end

            subgraph Data[Private data subnets]
                Postgres[(Amazon RDS PostgreSQL 16)]
                Cache[(Amazon ElastiCache Redis 7.1)]
            end
        end

        ECR[Amazon ECR<br/>frontend and backend images]
        Logs[Amazon CloudWatch Logs]
    end

    PublicALB -->|HTTP :80| Frontend
    Frontend -->|HTTP :3000| InternalALB
    InternalALB -->|HTTP :3000| Backend
    Backend -->|PostgreSQL :5432| Postgres
    Backend -->|Redis :6379| Cache
    IGW --> PublicALB
    App -. outbound internet .-> NAT
    NAT --> IGW
    ECR -. provides images to .-> Frontend
    ECR -. provides images to .-> Backend
    Frontend -. container logs .-> Logs
    Backend -. container logs .-> Logs
```

### How requests flow

1. A user reaches the public Application Load Balancer (ALB) over HTTP on port
   80. The ALB forwards the request to frontend tasks in private application
   subnets.
2. The frontend sends application API traffic to an internal ALB on port 3000.
   That ALB routes it to the backend tasks.
3. Backend tasks connect to PostgreSQL on port 5432 and Redis on port 6379.
4. ECS retrieves container images from ECR; frontend and backend logs go to
   CloudWatch Logs.

### Network and security

The VPC spans two availability zones. Each zone has a public subnet for the
internet-facing ALB and private subnets for application tasks, PostgreSQL, and
Redis. These are separate subnet groups by role; the application services do
not each get a dedicated subnet. A NAT Gateway provides outbound internet
connectivity from private subnets, while an Internet Gateway routes public
traffic to the public ALB.

Security groups restrict inbound traffic to the intended service path:

| From | To | Allowed traffic |
|---|---|---|
| Internet | Public frontend ALB | HTTP, TCP/80 |
| Frontend ALB | Frontend tasks | TCP/80 |
| Frontend tasks | Internal backend ALB | TCP/3000 |
| Internal backend ALB | Backend tasks | TCP/3000 |
| Backend tasks | PostgreSQL | TCP/5432 |
| Backend tasks | Redis | TCP/6379 |

ECS tasks have no public IP addresses. The database is encrypted at rest and
not publicly accessible. Redis is private but currently has no at-rest or
in-transit encryption, replication, or automatic failover. The ALBs currently
use HTTP rather than HTTPS; see [aws/architecture.md](./aws/architecture.md)
for the detailed component configuration and production considerations.

### Main components

| Component | Purpose and current configuration |
|---|---|
| VPC and subnets | `10.0.0.0/16` across two availability zones, with separate public, application, database, and Redis subnets |
| Frontend | ECS Fargate service behind the public ALB; default desired count is two |
| Backend | ECS Fargate service behind the internal ALB; default desired count is two |
| PostgreSQL | Private RDS PostgreSQL 16 instance; encrypted gp3 storage |
| Redis | Private single-node ElastiCache Redis 7.1 cluster |
| Container registry | Separate ECR repositories for frontend and backend; image scanning on push |
| Logging and metrics | CloudWatch log groups with 30-day retention; ECS Container Insights enabled |

The architecture is provisioned with Terraform in [`aws/`](./aws/). Its default
region is `eu-north-1`; resource sizes and container images are configurable
through Terraform variables.


## AWS CI provisioning

The manually dispatched `resource-provisioning` workflow checks out the public
application repository specified by the `REPOSITORY` secret. It provisions the
AWS infrastructure, builds and pushes the root Compose `frontend` and `backend`
services tagged with the application commit SHA, updates the ECS task
definitions, and waits for both ECS services to stabilize. Use the optional
`app_ref` input to select an application branch, tag, or commit; otherwise the
application repository's default branch is used. There is no push/merge trigger
or separate approval pause.

Before the first workflow run:

1. Bootstrap the remote Terraform state backend once:

   ```sh
   terraform -chdir=aws/state-bootstrap init
   terraform -chdir=aws/state-bootstrap apply -var="project_name=online-doctor"
   ```

   The outputs give the S3 bucket and DynamoDB lock table names. Keep the
   bootstrap `terraform.tfstate` private and backed up; the workflow cannot
   create or use this backend as part of the same Terraform initialization.
2. Set GitHub Actions repository variables `TF_PROJECT_NAME` (`online-doctor`),
   `TF_STATE_BUCKET`, and `TF_STATE_LOCK_TABLE` to the project name and
   bootstrap output values. Migrate any existing local AWS Terraform state
   before dispatching the workflow:

   ```sh
   terraform -chdir=aws init -migrate-state \
     -backend-config="bucket=<TF_STATE_BUCKET>" \
     -backend-config="key=online-doctor/terraform.tfstate" \
     -backend-config="region=eu-north-1" \
     -backend-config="dynamodb_table=<TF_STATE_LOCK_TABLE>" \
     -backend-config="encrypt=true"
   ```
3. Configure these GitHub Actions secrets: `REPOSITORY` (`owner/repo` for the
   public app repo), `AWS_ACCOUNT_ID`, `AWS_ROLE_NAME`, and `DB_PASSWORD`.
   Configure the assumed AWS role's GitHub OIDC trust and permissions for
   Terraform state access/locking, the managed AWS resources, ECR image push,
   and ECS service inspection.

Each successful Terraform plan is saved as a 30-day GitHub Actions artifact
containing Terraform's redacted text rendering; the binary plan remains on the
runner and is used for its corresponding apply. The workflow performs one
infrastructure plan/apply to ensure ECR exists, then builds/pushes both images
and performs a second plan/apply to deploy their immutable commit-SHA tags.


