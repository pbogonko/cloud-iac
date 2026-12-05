# AWS Application Architecture

## Overview

This architecture deploys a three-tier application in an AWS VPC:

- React frontend exposed through a public Application Load Balancer
- Node.js Express backend in private ECS Fargate tasks behind an internal Application Load Balancer
- PostgreSQL and Redis in private subnets with backend-only network access
- Container images stored in Amazon ECR

The public internet can reach only the frontend load balancer. The backend, PostgreSQL, and Redis are not directly internet-facing.

```mermaid
flowchart TB
    Internet((Internet)) -->|HTTP 80| FrontendALB

    subgraph AWS[AWS Region: eu-north-1]
        subgraph VPC[VPC: 10.0.0.0/16]
            IGW[Internet Gateway]
            NAT[NAT Gateway + Elastic IP]

            subgraph AZ1[Availability Zone A]
                subgraph Public1[Public Subnet 10.0.0.0/24]
                    FrontendALB[Public Application Load Balancer<br/>Frontend SG]
                end

                subgraph App1[Private App Subnet 10.0.10.0/24]
                    FrontendTasks[React ECS Fargate tasks<br/>Frontend SG / port 80]
                    BackendTasks[Node.js ECS Fargate tasks<br/>Backend SG / port 3000]
                    BackendALB[Internal Application Load Balancer<br/>Backend SG / port 3000]
                end

                subgraph DB1[Private Database Subnet 10.0.20.0/24]
                    RDS[(PostgreSQL 16<br/>Encrypted RDS<br/>Postgres SG / 5432)]
                end

                subgraph Redis1[Private Cache Subnet 10.0.30.0/24]
                    Redis[(Single-node Redis 7.1<br/>Private network only<br/>Redis SG / 6379)]
                end
            end

            subgraph AZ2[Availability Zone B]
                subgraph Public2[Public Subnet 10.0.1.0/24]
                    FrontendALB2[Public ALB node]
                end

                subgraph App2[Private App Subnet 10.0.11.0/24]
                    FrontendTasks2[React ECS Fargate tasks]
                    BackendTasks2[Node.js ECS Fargate tasks]
                    BackendALB2[Internal ALB node]
                end

                subgraph DB2[Private Database Subnet 10.0.21.0/24]
                    DBSubnet2[Subnet in RDS subnet group]
                end

                subgraph Redis2[Private Cache Subnet 10.0.31.0/24]
                    RedisSubnet2[Subnet in Redis subnet group]
                end
            end

            ECR[ECR repositories<br/>Frontend and backend images]
            Logs[CloudWatch Logs<br/>30-day retention]
            ECS[ECS Fargate cluster<br/>Container Insights]
        end
    end

    FrontendALB -->|Target group / 80| FrontendTasks
    FrontendALB2 -->|Target group / 80| FrontendTasks2
    FrontendTasks -->|BACKEND_URL / 3000| BackendALB
    FrontendTasks2 -->|BACKEND_URL / 3000| BackendALB2
    BackendALB -->|Target group / 3000| BackendTasks
    BackendALB2 -->|Target group / 3000| BackendTasks2
    BackendTasks -->|PostgreSQL / 5432| RDS
    BackendTasks2 -->|PostgreSQL / 5432| RDS
    BackendTasks -->|Redis / 6379| Redis
    BackendTasks2 -->|Redis / 6379| Redis

    ECS -.-> FrontendTasks
    ECS -.-> BackendTasks
    ECR -.-> ECS
    FrontendTasks -.-> Logs
    BackendTasks -.-> Logs

    IGW --> FrontendALB
    NAT --> IGW
    App1 -.-> NAT
    App2 -.-> NAT
```

## Network Layout

| Layer | Subnet | Route | Internet exposure |
|---|---|---|---|
| Public load balancer | `10.0.0.0/24`, `10.0.1.0/24` | Internet Gateway | Public frontend ALB only |
| Application | `10.0.10.0/24`, `10.0.11.0/24` | NAT Gateway | No public IP on ECS tasks |
| PostgreSQL | `10.0.20.0/24`, `10.0.21.0/24` | Private route table | Not publicly accessible |
| Redis | `10.0.30.0/24`, `10.0.31.0/24` | Private route table | Not publicly accessible |

All resources are configured for `eu-north-1`, using its `a` and `b` availability zones. Public subnets support the internet-facing ALB and NAT Gateway; private route tables provide outbound internet access for application tasks through that NAT Gateway.

## Request Flow

1. A client sends an HTTP request to the public frontend ALB.
2. The ALB forwards traffic on port 80 to React ECS Fargate tasks in private application subnets.
3. The frontend sends API requests to the internal backend ALB on port 3000.
4. The internal ALB forwards requests on port 3000 to Node.js Express ECS tasks.
5. The backend connects to PostgreSQL on port 5432 and the private Redis node on port 6379.
6. ECS task logs are sent to CloudWatch Logs.

## Security Boundaries

| Source | Destination | Allowed protocol |
|---|---|---|
| Internet | Public frontend ALB | HTTP TCP/80 |
| Frontend ALB | Frontend ECS tasks | TCP/80 |
| Frontend ECS tasks | Internal backend ALB | TCP/3000 |
| Backend ALB | Backend ECS tasks | TCP/3000 |
| Backend ECS tasks | PostgreSQL | TCP/5432 |
| Backend ECS tasks | Redis | TCP/6379 |

Security groups use referenced security-group rules instead of unrestricted subnet CIDRs. PostgreSQL and Redis security groups allow ingress only from the backend ECS task security group.

Additional controls:

- ECS tasks run without public IP addresses.
- RDS storage is encrypted and RDS is not publicly accessible.
- Redis runs as a single private cache node with no replication group, replicas, transit encryption, or at-rest encryption. Its security group permits access only from backend tasks.
- RDS uses automated backups with seven-day retention.
- RDS PostgreSQL logs are exported to CloudWatch.
- ECS Container Insights is enabled.
- ECR repositories enable image scanning on push.
- ECS task execution and task IAM roles are separated.

## Infrastructure Components

| Component | Configuration |
|---|---|
| VPC | `10.0.0.0/16`, DNS support and hostnames enabled |
| Public subnets | 2 subnets across 2 availability zones |
| Application subnets | 2 private subnets for ECS tasks and internal ALB |
| Database subnets | 2 private subnets for RDS |
| Redis subnets | 2 private subnets for ElastiCache |
| ECS | Fargate cluster with separate frontend and backend services |
| Frontend | 256 CPU, 512 MB memory by default |
| Backend | 512 CPU, 1024 MB memory by default |
| PostgreSQL | PostgreSQL 16, `db.t3.micro`, 20 GB gp3 storage, autoscaling to 100 GB |
| Redis | Redis 7.1, `cache.t3.micro`, one node, no replication or encryption |
| Frontend image | Configurable container image; default `nginx:1.27-alpine` |
| Backend image | Configurable container image; default `node:20-alpine` |

## Outputs

- `frontend_url`: public frontend ALB DNS name
- `backend_url`: private internal backend ALB DNS name
- `database_endpoint`: private PostgreSQL endpoint
- `redis_endpoint`: private Redis node endpoint

## Production Gaps

- Add HTTPS listeners and an ACM certificate for the public and internal ALBs.
- Move database and Redis credentials to AWS Secrets Manager or ECS secrets instead of task environment variables.
- The standalone Redis cache has no replication, encryption, or automatic failover.
- Consider enabling Multi-AZ RDS for production availability.
- Add a DNS record and custom domain for the frontend.
- Configure ECS auto scaling and application health endpoints.
- Replace permissive ECS task egress rules with destination-specific rules where practical.
- Add AWS WAF to the public ALB if internet application protection is required.
