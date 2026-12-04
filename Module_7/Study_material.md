# GitOps and ArgoCD

## DevOps, IaC, GitOps, and Platform Engineering

Cloud-native applications are often built by multiple teams, deployed frequently, and run across distributed servers and containers. At this scale, manual operations become a bottleneck. To manage this complexity, organizations rely on four interconnected practices:   
- DevOps  
- Infrastructure as Code (IaC)  
- GitOps  
- Platform Engineering.  

### DevOps

DevOps unites software development and IT operations to deliver applications faster and more reliably. Rather than working in silos, teams collaborate within a continuous, automated loop to build, test, and release software safely.
Core DevOps practices include:
- Continuous Integration (CI): Automatically building and testing code changes.  
- Continuous Delivery/Deployment (CD): Automatically releasing validated code to production.  
- Feedback Loops: Using monitoring and logging to continuously improve software.  
- Infrastructure as Code: Managing environments programmatically.  

### Infrastructure as Code (IaC)

Historically, infrastructure was configured manually, making setups slow, error-prone, and difficult to replicate. Infrastructure as Code (IaC) solves this by defining and provisioning servers, networks, and cloud resources using machine-readable configuration files. This makes infrastructure  
- Repeatable: It is possible to spin up identical environments from the exact same codebase.
- Version Controlled: All infrastructure changes are tracked, reviewed, and audited in Git.
- Automated: Provision and tear down resources is done automatically without manual intervention.
- Self-Documented: Configuration files serve as up-to-date architectural documentation.


### GitOps

GitOps extends IaC by establishing Git repository as the single source of truth for both application code and infrastructure. Instead of applying changes directly to a live environment, teams submit pull requests to a Git repository. A GitOps tool such as Argo CD continuously monitors the repository and synchronizes the Kubernetes cluster to match that desired state.
This approach ensures:  
- Declarative State: Git repository always reflects the exact desired state of the system.  
- Auditability: Every change is tied to a version-controlled commit history.  
- Pull-Request Deployments: Merging a pull request automatically triggers updates.  
- Rapid Rollbacks: Reverting a bad deployment is as simple as reverting a Git commit.  

### Platform Engineering

As cloud-native ecosystems expand, developers face increasing complexity of managing Kubernetes, networking, security, and CI/CD pipelines. Platform Engineering addresses this by building an Internal Developer Platform (IDP) that offers self-service tools and ready-made workflows. A typical internal platform provides:  
- Standardized application templates
- Pre-configured CI/CD pipelines  
- Abstracted Kubernetes and cloud access
- Built-in monitoring, observability, and security guardrails
By abstracting away underlying infrastructure complexity, Platform Engineering makes it possible for developers to focus on building applications instead of managing infrastructure.  

### How They Work Together?
Each of these solves a distinct part of the cloud-native lifecycle: DevOps establishes the collaborative culture and delivery pipeline, IaC automates environment provisioning, GitOps enforces reliable, version-controlled deployments, and Platform Engineering packages these capabilities into a seamless, self-service developer experience.  


  
## Gitops
As explained above a Git repository is the single source of truth. In short: "If it isn't in Git, it doesn't exist". The entire state is in Git repository. It is possible to instantly recover from a failed deployment and restore a previous known-good state. Instead of manual updates, a software agent like **Argo CD** automatically pulls this desired state from the repository and applies it to the Kubernetes cluster. It also constantly fixes "drift" — meaning if a developer manually alters a live service, Argo CD immediately detects the discrepancy and overwrites it to match Git.  

```
git push
    │
    ▼
Git Repository (GitHub)
    │
    ▼
Argo CD 
    │
    ▼
Kubernetes Cluster
```

| Traditional  |	GitOps  |
| ---------| -----------|
| Engineer runs ```kubectl apply``` manually	|Engineer pushes changes to Git|
|Live cluster drifts from documentation|	Git is always the single source of truth|
|Ad-hoc changes go undocumented	|Every change is tracked and auditable|
|Manual, error-prone deployments|	Automated, self-healing deployments|
 

### Argo CD

Argo CD is a GitOps continuous delivery tool built specifically for Kubernetes. As a graduated project of the Cloud Native Computing Foundation (CNCF), it has become the industry standard for managing modern cloud-native infrastructure.
Think of Argo CD as a persistent 'watchdog' living inside Kubernetes cluster that acts as a bridge between Git repository (the "Desired State") and the cluster (the "Live State"). Argo CD operates in pull mode, which means that it continuously monitors the Git repository 24/7, automatically pulling and applying new commits from within the cluster the moment they are detected. 

__Argo CD Installation__  

1. Install ArgoCD on top of the EKS cluster by running terraform code located in ```argocd_terraform``` directory.  
After the installation is complete, check that argoCD pods are up and running.  
```
kubectl get pods -n argocd
NAME                                                READY   STATUS    RESTARTS   AGE
argocd-application-controller-0                     1/1     Running   0          14m
argocd-applicationset-controller-5f5cb78cf6-fk2r9   1/1     Running   0          14m
argocd-dex-server-75d66d484d-vd5t2                  1/1     Running   0          14m
argocd-notifications-controller-7b7c7fb786-xz8kb    1/1     Running   0          14m
argocd-redis-78585bd56d-6858l                       1/1     Running   0          14m
argocd-repo-server-595d965b4f-zz67f                 1/1     Running   0          14m
argocd-server-c5d49c-tjs2s                          1/1     Running   0          14m
```
2. Log in to ArgoCD GUI.
 
To get ArgoCD URL check the ```argocd-server```service external IP-address:  

```
kubectl get svc -n argocd
NAME                               TYPE           CLUSTER-IP       EXTERNAL-IP                                                               PORT(S)                      AGE
argocd-application-controller      ClusterIP      None             <none>                                                                    <none>                       15m
argocd-applicationset-controller   ClusterIP      10.100.63.113    <none>                                                                    7000/TCP                     15m
argocd-dex-server                  ClusterIP      10.100.143.230   <none>                                                                    5556/TCP,5557/TCP            15m
argocd-redis                       ClusterIP      10.100.220.35    <none>                                                                    6379/TCP                     15m
argocd-repo-server                 ClusterIP      10.100.101.181   <none>                                                                    8081/TCP                     15m
argocd-server                      LoadBalancer   10.100.228.185   a463a9f8577df4eb4af8c834dddfeb7c-2144493079.us-east-1.elb.amazonaws.com   80:30259/TCP,443:32734/TCP   15m
```
To get password for user ```admin``` run the command:  

```
kubectl get secret argocd-initial-admin-secret -n argocd -o jsonpath="{.data.password}" | base64 -d
YrxcyF8DrdOriJcB

```
Log into argocd GUI: ```http://a463a9f8577df4eb4af8c834dddfeb7c-2144493079.us-east-1.elb.amazonaws.com```  

<img src="../pictures/argocd_gui.png" width=700>

3. Create and Apply AppProject and Application resources
An **AppProject** groups Applications together to enforce multi-tenancy, security, and governance. Every Application must be assigned to an AppProject. While the default project has no restrictions, custom projects restrict:  
- Allowed Sources (sourceRepos): Permitted Git repositories.  
- Allowed Destinations (destinations): Permitted target clusters and namespaces.  
- Allowed Resources: Whitelisted or blacklisted Kubernetes object kinds.  
- RBAC Roles: Project-specific user permissions.  

An **Application** is the fundamental unit of deployment in Argo CD. It represents a single deployable workload (like a microservice, a database, or a Helm chart) and acts as the bridge between the Git repository and the Kubernetes cluster. An Application manifest, tells Argo CD three main things:  
- Source: Which Git repository and folder contains the Kubernetes manifests.
- Destination: Which Kubernetes cluster and namespace those manifests should be deployed into.
- Sync Policy: Whether Argo CD should synchronize changes automatically when Git updates, enable self-healing to fix manual cluster drift, or prune deleted resources.
  
```
# ---------------
# AppProject.yaml
# ---------------
apiVersion: argoproj.io/v1alpha1
kind: AppProject
metadata:
  name: course-project
  namespace: argocd
spec:
  description: Kubernetes course applications

  sourceRepos:
    - https://github.com/johannaheinonen/k8s-course.git

  destinations:
    - namespace: default
      server: https://kubernetes.default.svc

  clusterResourceWhitelist:
    - group: '*'
      kind: '*'

  namespaceResourceWhitelist:
    - group: '*'
      kind: '*'
```

```
kubectl apply -f appProject.yaml
appproject.argoproj.io/course-project created

kubectl get appprojects -n argocd
NAME             AGE
course-project   9s
default          31m

kubectl get applications -n argocd
No resources found in argocd namespace.

```
The ```Application.yaml``` assumes that the folder structure in Git repository is the following:  
```
Module_7/
└── argocd_config/
    ├── AppProject.yaml
    ├── Application.yaml
    └── nginx/
        ├── deployment.yaml
        └── service.yaml
```

```
# ----------------
# Application.yaml
# ----------------
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: nginx-demo
  namespace: argocd
spec:
  project: course-project

  source:
    repoURL: https://github.com/johannaheinonen/k8s-course.git
    targetRevision: main
    path: Module_7/argocd_config/nginx

  destination:
    server: https://kubernetes.default.svc
    namespace: default

  syncPolicy:
    automated:
      prune: true
      selfHeal: true

    syncOptions:
      - CreateNamespace=true

```
 
```
kubectl apply -f application.yaml
application.argoproj.io/nginx-demo created

kubectl get applications -n argocd
NAME         SYNC STATUS   HEALTH STATUS
nginx-demo   Synced        Healthy
=> argocd gui frontpage sees this - check screen shot
```
This is now visible in GUI:  

<img src="../pictures/argocd_app.png" width=700>

The status is still ```unknown``` because the test application (```nginx```) manifests are not pushed to Git repository. The next step is to push ```nginx``` application deployment and service yamls to ```Module_7/argocd_config/nginx``` folder.  

```
# ---------------------
# nginx_deployment.yaml
# ---------------------
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx
spec:
  replicas: 1
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
        - name: nginx
          image: nginx:1.27
          ports:
            - containerPort: 80
---
# ------------------
# nginx_service.yaml
# ------------------
apiVersion: v1
kind: Service
metadata:
  name: nginx-service
spec:
  selector:
    app: nginx
  ports:
    - port: 80
      targetPort: 80
  type: ClusterIP
```
**Notice:** The whole point of ArgoCD is that you **do not apply** these manifests, but ```argoCD``` does it automatically. After that the application becomes ```Synced``` and visible in GUI.  

```
kubectl get applications -n argocd
NAME         SYNC STATUS   HEALTH STATUS
nginx-demo   Synced        Healthy

```

<img src="../pictures/argocd_nginx.png" width=700>



### Experiments
1. Change the number of replicas from 1 to 3 in ```deployment_nxinx.yaml``` file.  

```
kubectl get deployments
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
nginx   1/1     1            1           18m
=>
kubectl get deployments
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
nginx   3/3     3            3           18m
```

<img src="../pictures/argocd_rs3.png" width=700>

2. Delete the deployment manually and wait to see how ```ArgoCD``` creates it again.    

```
kubectl delete deployments nginx
deployment.apps "nginx" deleted from default namespace

kubectl get deployments
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
nginx   0/3     3            0           2s

kubectl get deployments
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
nginx   1/3     3            1           26s

kubectl get deployments
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
nginx   3/3     3            3           29s
```

3. What happens, if you change the image version:  ```nginx:1.27 -> nginx:1.28```? 


