# 📈 Auto-Scaling EC2 Setup

**An Auto Scaling group of web servers behind an Application Load Balancer that scales out on CPU load**

![AWS](https://img.shields.io/badge/AWS-EC2%20Auto%20Scaling-orange?logo=amazonec2&logoColor=white)
![ALB](https://img.shields.io/badge/Load%20Balancer-ALB-8C4FFF)
![Region](https://img.shields.io/badge/Region-ap--south--1%20(Mumbai)-blue)
![Status](https://img.shields.io/badge/Status-Completed-brightgreen)

---

## 👤 Intern Details

| Field | Details |
|---|---|
| **Intern ID** | CIS266 |
| **Full Name** | Nihar Giniya |
| **No. of Weeks** | 4 (02 December 2026 to 30 December 2026) |
| **Project Name** | Auto-Scaling EC2 Setup |
| **Project Scope** | Launch web servers on Amazon EC2 using a launch template, place them behind an Application Load Balancer, and manage them with an Auto Scaling group that adds instances automatically when average CPU utilization rises above 50%. |
| **Internship** | Cloud Computing Internship, CodTech IT Solutions |

---

## 📌 Table of Contents

1. [Project Overview](#-project-overview)
2. [Objectives](#-objectives)
3. [Architecture](#-architecture)
4. [Configuration Summary](#-configuration-summary)
5. [Project Structure](#-project-structure)
6. [User Data Script](#-user-data-script)
7. [Step-by-Step Implementation](#-step-by-step-implementation)
8. [Testing and Verification](#-testing-and-verification)
9. [Troubleshooting](#-troubleshooting)
10. [Security Considerations](#-security-considerations)
11. [Cleanup and Cost](#-cleanup-and-cost)
12. [Key Learnings](#-key-learnings)
13. [Conclusion](#-conclusion)

---

## 📖 Project Overview

This project builds a web tier that adjusts its own size. Instances are created from a **launch template** that installs Apache and publishes a page showing the instance ID and Availability Zone. An **Application Load Balancer** spreads traffic across the instances, and an **Auto Scaling group** keeps between 1 and 3 instances running. A **target tracking policy** adds an instance when average CPU stays above 50%.

To demonstrate scaling without logging in to any server, the user-data script starts a timed CPU load test (`stress-ng`) three minutes after each instance boots. The load pushes CPU above the target, and the group scales out from 2 to 3 instances.

## 🎯 Objectives

- Create a launch template for identical web servers.
- Set up an Application Load Balancer and target group with health checks.
- Create an Auto Scaling group across multiple Availability Zones.
- Configure a CPU-based target tracking scaling policy.
- Verify load balancing and capture an automatic scale-out event.

## 🏗️ Architecture

```
            Internet
               │  HTTP :80
               ▼
   Application Load Balancer (web-alb)
   Internet-facing, 3 Availability Zones
               │
               ▼
        Target Group (web-tg)
        health check path: /
               │
    ┌──────────┼──────────┐
    ▼          ▼          ▼
 EC2 (1a)   EC2 (1b)   EC2 (1c)      t3.micro, Amazon Linux 2023
    └──────────┴──────────┘
               ▲
   Auto Scaling Group (web-asg)
   min 1 | desired 2 | max 3
   Policy: Average CPU utilization = 50%
```

## ⚙️ Configuration Summary

| Component | Setting |
|---|---|
| Region | Asia Pacific (Mumbai) `ap-south-1` |
| Security group | `web-sg`, inbound HTTP 80 from `0.0.0.0/0` |
| Launch template | `web-template`, Amazon Linux 2023, `t3.micro`, user data script |
| Target group | `web-tg`, instance targets, HTTP 80, health check path `/` |
| Load balancer | `web-alb`, Application, internet-facing, Availability Zones 1a, 1b, 1c |
| Auto Scaling group | `web-asg`, desired 2, minimum 1, maximum 3, ELB health checks on |
| Scaling policy | Target tracking, Average CPU utilization, target 50, 300 s warm-up |

## 📂 Project Structure

```
aws-autoscaling-ec2/
├── README.md
├── user-data.sh
└── screenshots/
    ├── 01-security-group.png
    ├── 02-launch-template.png
    ├── 03-target-group.png
    ├── 04-load-balancer.png
    ├── 05-auto-scaling-group.png
    ├── 06-scaling-policy.png
    ├── 07-targets-healthy.png
    ├── 08-website-instance-a.png
    ├── 09-website-instance-b.png
    ├── 10-scale-out-activity.png
    ├── 11-three-instances.png
    └── 12-cpu-monitoring.png
```

## 💻 User Data Script

Saved as [`user-data.sh`](user-data.sh) and pasted into the launch template under **Advanced details → User data**.

```bash
#!/bin/bash
# Install and start the Apache web server and the stress tool
dnf update -y
dnf install -y httpd stress-ng
systemctl enable --now httpd

# Read this instance's ID and Availability Zone (IMDSv2)
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
IID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/placement/availability-zone)

# Home page shows which instance answered the request
echo "<h1>Hello from Codtech Auto Scaling</h1><p>Instance: $IID</p><p>AZ: $AZ</p>" > /var/www/html/index.html

# Load test: starts 3 minutes after boot and runs for 15 minutes
sleep 180
nice -n 19 stress-ng --cpu 2 --cpu-load 80 --timeout 900s &
```

> The last two lines are only there to demonstrate scaling. A production template would not include them.

---

## 🚀 Step-by-Step Implementation

### Step 1: Create the security group

EC2 → **Security Groups** → **Create security group**. Name `web-sg`, description `Allow HTTP`, default VPC, inbound rule **HTTP (80)** from `0.0.0.0/0`.

![Security group](screenshots/01-security-group.png)

### Step 2: Create the launch template

EC2 → **Launch Templates** → **Create launch template**.

- Name: `web-template`
- AMI: Amazon Linux 2023
- Instance type: `t3.micro`
- Security group: `web-sg`
- Advanced details → User data: the script above

![Launch template](screenshots/02-launch-template.png)

### Step 3: Create the target group

EC2 → **Target Groups** → **Create target group**. Target type **Instances**, name `web-tg`, HTTP port 80, health check path `/`. No targets are registered manually, because the Auto Scaling group registers them.

![Target group](screenshots/03-target-group.png)

### Step 4: Create the Application Load Balancer

EC2 → **Load Balancers** → **Create load balancer** → **Application Load Balancer**. Name `web-alb`, internet-facing, default VPC, three Availability Zones, security group `web-sg`, listener HTTP 80 forwarding to `web-tg`.

![Load balancer](screenshots/04-load-balancer.png)

### Step 5: Create the Auto Scaling group

EC2 → **Auto Scaling Groups** → **Create Auto Scaling group**.

- Name `web-asg`, launch template `web-template` (latest version)
- Same Availability Zones as the load balancer
- Attach to the existing target group `web-tg` and turn on ELB health checks
- Desired capacity **2**, minimum **1**, maximum **3**

![Auto Scaling group](screenshots/05-auto-scaling-group.png)

### Step 6: Add the scaling policy

In the same wizard (or later under **Automatic scaling**), add a **Target tracking scaling policy** with metric **Average CPU utilization** and target value **50**.

![Scaling policy](screenshots/06-scaling-policy.png)

### Step 7: Verify the targets and the website

After about five minutes both instances registered with the target group and passed the health check.

![Healthy targets](screenshots/07-targets-healthy.png)

Opening the load balancer DNS name returns the page from one instance, and a refresh returned the page from another instance in a different Availability Zone. This confirms that the load balancer is sharing traffic.

| Request | Instance | Availability Zone |
|---|---|---|
| First load | `i-04cafa7be62c6c655` | `ap-south-1b` |
| After refresh | `i-04f53f741c0c01cb4` | `ap-south-1c` |

![Website, instance A](screenshots/08-website-instance-a.png)
![Website, instance B](screenshots/09-website-instance-b.png)

### Step 8: Observe the scale-out

Three minutes after boot, the load test started on each instance. CPU utilization climbed to about 80%, which pushed the average above the 50% target. The CloudWatch alarm created by the policy moved to the `ALARM` state and the Auto Scaling group raised the desired capacity from 2 to 3. A new instance (`i-085b73d76ecd890af`) was launched.

![Scale-out activity](screenshots/10-scale-out-activity.png)

The EC2 console then showed three running instances, one in each Availability Zone, all passing 3/3 status checks.

![Three instances](screenshots/11-three-instances.png)

The group's CPU graph shows the jump caused by the load test.

![CPU monitoring](screenshots/12-cpu-monitoring.png)

---

## ✅ Testing and Verification

| # | Test | Expected result | Status |
|---|---|---|---|
| 1 | Targets registered with `web-tg` | 2 targets, both healthy | ✅ Passed |
| 2 | Open the load balancer DNS name | Web page loads over HTTP | ✅ Passed |
| 3 | Refresh the page repeatedly | Different instance ID and Availability Zone appear | ✅ Passed |
| 4 | Raise CPU above 50% | Alarm triggers and desired capacity changes from 2 to 3 | ✅ Passed |
| 5 | Check instances after scale-out | 3 instances running, 3/3 status checks passed | ✅ Passed |

Scale-in (removing the extra instance after the load stops) is expected after the load test ends and the CPU alarm clears. It was not captured in the screenshots.

## 🧰 Troubleshooting

| Problem | Cause | Fix |
|---|---|---|
| Targets stay `unhealthy` or `initial` | Apache is still installing, or port 80 is blocked | Wait five minutes, check the health check path is `/` and `web-sg` allows port 80 |
| `502` or `503` from the load balancer | No healthy targets yet | Check the target group and wait for the instances to pass health checks |
| Page does not load | Using `https://` | The listener is HTTP only, so use `http://` |
| No scale-out | CPU average below 50%, or warm-up not finished | Check the Monitoring tab, wait 10 to 15 minutes, or lower the target value |
| Same instance on every refresh | Browser keep-alive connection | Refresh several times, or use a private window or `curl` |

## 🔒 Security Considerations

- A single security group (`web-sg`) is shared by the load balancer and the instances, and it allows HTTP from anywhere. This is acceptable for a lab, but it also means the instances can be reached directly.
- A better design uses two groups: the load balancer group allows HTTP from the internet, and the instance group allows HTTP **only from the load balancer group**.
- No SSH port is open and no key pair is used, so there is no remote login to the instances.
- Traffic is HTTP only. A production setup would add an HTTPS listener with an ACM certificate.
- No access keys or passwords are stored in this repository, and the AWS account ID is hidden in the screenshots.

## 🧹 Cleanup and Cost

The load balancer and the instances are billed while they exist, so everything was removed after testing. Delete in this order:

1. Auto Scaling group `web-asg` (this terminates the instances)
2. Load balancer `web-alb`
3. Target group `web-tg`
4. Launch template `web-template`
5. Security group `web-sg`

## 📚 Key Learnings

- How launch templates and user data create identical servers automatically.
- How an Application Load Balancer, target group and health checks work together.
- How an Auto Scaling group keeps capacity within a minimum and maximum across Availability Zones.
- How target tracking policies use a CloudWatch alarm to add or remove instances.
- Why warm-up time and health check grace periods matter.
- The cost side of cloud design: some resources bill by the hour, so clean up promptly.

## 🏁 Conclusion

The web tier was built with a launch template, an Application Load Balancer and an Auto Scaling group. Traffic was shared across Availability Zones, and when CPU load rose above the 50% target the group scaled out from two to three instances without any manual action.

---

**Made by Nihar Giniya** | Intern ID: CIS266 | CodTech IT Solutions
