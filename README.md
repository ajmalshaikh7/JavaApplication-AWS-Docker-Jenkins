# Java Web Application — Jenkins CI/CD Pipeline on AWS

Deploy a Java web application to Apache Tomcat on Amazon EC2. One Jenkins build checks out the source from GitHub, packages it with Maven, builds a Docker image, replaces the running container, and checks that the application responds.

**Deployment trigger:** Select **Build Now** in Jenkins after pushing a change to GitHub.

## Contents

[Architecture](#architecture) · [Prerequisites](#prerequisites) · [Repository Structure](#repository-structure) · [Quick Start](#quick-start) · [Recovery Workflow](#recovery-workflow) · [Deployment Permissions](#deployment-permissions) · [Verified Results](#verified-results) · [Troubleshooting](#troubleshooting) · [Credits](#credits)

## Architecture

```mermaid
flowchart TD
    G["GitHub • source, Jenkinsfile and Dockerfile"]
    subgraph EC2["Amazon EC2 • Amazon Linux 2023"]
        J["Jenkins • port 8081"]
        M["Maven"]
        D["Docker image • java-tomcat-app"]
        T["Tomcat container • java-tomcat"]
        J -->|Build WAR| M
        M -->|Copy WAR as ROOT.war| D
        D -->|Replace container| T
        J -.->|Check localhost:8080| T
    end
    G -->|Checkout| J
    B["Browser"] -->|HTTP on port 8080| T
```

Jenkins and Docker run on the same EC2 instance. Tomcat runs inside the container. The [Dockerfile](Dockerfile) copies the web application archive (WAR) into Tomcat as `ROOT.war`, so the application opens at `/`.

### Pipeline stages

| Stage | What happens |
| --- | --- |
| Checkout | Jenkins retrieves the configured Git branch into its workspace. |
| Build WAR | `mvn clean package` creates `target/java-tomcat-maven-example.war`. |
| Build Docker Image | Docker packages the WAR with Tomcat 9 and Java 8 as `java-tomcat-app`. |
| Deploy Tomcat | Jenkins removes the existing `java-tomcat` container if present and starts its replacement with `-p 8080:8080`. |
| Check Page | Jenkins waits five seconds and requests the home page from the EC2 host. |

The [Jenkinsfile](Jenkinsfile) disables concurrent builds so two deployments cannot replace the same container at once. The application is briefly unavailable while Tomcat starts.

## Prerequisites

- An Amazon Linux 2023 EC2 instance with Git, a JDK, Maven, Docker, and curl.
- Jenkins running on port `8081` with the Pipeline and Git plugins and an available executor on the deployment host.
- Access to the Git repository and Docker base image from the host.
- Host port `8080` available for the application. Allow browser access from the intended client IP and restrict Jenkins access to administrators.

## Repository Structure

```text
.
├── src/main/webapp/
│   ├── index.jsp          # Greeting displayed in the browser
│   └── WEB-INF/web.xml    # Java web application configuration
├── pom.xml                # Maven build and WAR packaging
├── Dockerfile             # Tomcat runtime and application archive
├── Jenkinsfile            # Five pipeline stages
├── Procfile               # Alternate launch command from the sample app
└── README.md
```

## Quick Start

### 1. Clone the repository

For local edits, replace `<repository-url>` with the Git clone URL.

```bash
git clone <repository-url> java-tomcat-jenkins
cd java-tomcat-jenkins
```

### 2. Configure Jenkins

Create a **Pipeline** job and enter the following settings.

| Setting | Value |
| --- | --- |
| Definition | Pipeline script from SCM |
| SCM | Git |
| Repository URL | The same Git URL used above |
| Branch Specifier | `*/main` |
| Script Path | `Jenkinsfile` |

Save the job. Jenkins checks out its own copy of the repository when the build runs.

### 3. Run the deployment

Select **Build Now** and open **Console Output**. A successful run ends with `Finished: SUCCESS`.

### 4. Health check

The final stage runs these commands on EC2.

```bash
sleep 5
curl -f http://localhost:8080/
```

A connection failure or an HTTP error such as 404 or 500 fails the stage. A successful request confirms that the page responds. The browser check below verifies which content was deployed.

### 5. Browser verification

Open `http://<ec2-public-ip>:8080/`. To test a new release, change the greeting in [index.jsp](src/main/webapp/index.jsp), then commit and push the change.

```bash
git add src/main/webapp/index.jsp
git commit -m "Update application greeting"
git push origin main
```

Select **Build Now** again. After the build succeeds, refresh the page and compare the greeting with the latest commit.

## Recovery Workflow

```mermaid
flowchart TD
    A["Build failed"] --> B{"Did deployment start?"}
    B -->|No| C["Fix the checkout or build error"]
    B -->|Yes| D["Inspect container status and Tomcat logs"]
    D --> E{"Does the page respond now?"}
    E -->|Yes| F["Review the startup delay and verify the greeting"]
    E -->|No| G["Fix the fault or revert the faulty commit"]
    C --> H["Run Build Now again"]
    G --> H
    H --> I["Verify the HTTP response and page content"]
```

Recovery is manual. If a release is faulty, revert the change in Git, push the correction, and rebuild. The pipeline replaces the existing container before checking the new one.

## Deployment Permissions

Jenkins runs Docker commands under its Linux service account. Check access from that account on the EC2 host.

```bash
sudo -u jenkins docker ps
```

The lab grants the Jenkins account Docker group membership. This gives it root-equivalent control of the host. Limit who can change the pipeline, its source branch, and the job configuration.

## Verified Results

| Check | Result |
| --- | --- |
| Maven packaging | Generated the WAR used by the Docker build |
| Container deployment | Tomcat served the application at `/` on port `8080` |
| HTTP verification | The Check Page stage passed and Jenkins reported `SUCCESS` |
| Release verification | A second deployment displayed the updated greeting in the browser |

## Troubleshooting

| Symptom | Cause and resolution |
| --- | --- |
| Waiting for next available executor | Jenkins took the node offline because the entire temporary filesystem was smaller than its 1 GiB threshold. The lab used a 512 MiB threshold after checking capacity. |
| Permission denied on `/var/run/docker.sock` | The Jenkins service account lacked Docker access. Updating its group membership and restarting Jenkins resolved the error. |
| Application works locally but fails in the browser | The initial mapping bound port 8080 to loopback. Publishing `8080:8080` allowed access through the host network interface. |
| curl reported exit code 52 | Tomcat returned an empty reply immediately after deployment. A later request succeeded. The pipeline now waits five seconds before checking. |

To investigate a failed deployment, run these commands on EC2.

```bash
docker ps -a
docker logs --tail 50 java-tomcat
curl -i http://localhost:8080/
```

## Credits

Adapted from the `java-tomcat-maven-example` sample web application. This repository uses Jenkins and Docker to build, deploy, and verify the application on EC2.
i
