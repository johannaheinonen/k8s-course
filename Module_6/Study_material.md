# Managed Kubernetes
When Kubernetes is installed with ```kubeadm```, the Kubernetes cluster is built and operated by the organization itself. This approach provides maximum control over the environment, but also requires significant operational effort. With a managed Kubernetes service such as Amazon EKS, Azure Kubernetes Service (AKS), or Google Kubernetes Engine (GKE), much of the Kubernetes infrastructure is managed by the cloud provider.  

## Managed Kubernetes Control Plane
Managed Kubernetes platform like EKS reduces the operational effort required to run Kubernetes clusters. EKS manages the Kubernetes control plane components, including the API Server, Scheduler, Controller Manager, and etcd, allowing administrators to focus on applications rather than infrastructure management.  

The EKS control plane is deployed across multiple Availability Zones (AZs), providing **high availability** and resilience without requiring additional configuration. AWS is responsible for maintaining, patching, and scaling the control plane.  

## Integration with AWS IAM
EKS integrates directly with AWS Identity and Access Management (IAM), allowing AWS IAM users, roles, and AWS SSO identities to authenticate to Kubernetes clusters. Instead of managing separate Kubernetes credentials, access can be controlled through existing AWS identity management mechanisms. For example, the following command automatically configures ```kubectl``` to access an EKS cluster using AWS credentials:  

```
aws eks update-kubeconfig --name k8s-course-eks
Added new context arn:aws:eks:us-east-1:975050003114:cluster/k8s-course-eks to /home/admin/.kube/config

kubectl get nodes
NAME                            STATUS   ROLES    AGE   VERSION
ip-172-31-17-142.ec2.internal   Ready    <none>   22m   v1.37.1-eks-9adbfea
```
## Loadbalancers and Ingress
One of the most visible benefits of managed Kubernetes is its integration with Cloud provider networking services. Kubernetes Service of ```type LoadBalancer``` can automatically provision AWS load balancers, making applications accessible from outside the cluster without manually configuring networking resources.  
```
                      Internet                                                    
                     /      \
                    /        \
                   /          \
                  /            \
         AWS Load Balancer  AWS Load Balancer
                 |                  |
          app1-service        app2-service
                 |                  |
             app1-pod           app2-pod
```

EKS also supports Kubernetes **Ingress** resources through the AWS Load Balancer Controller. The Ingress Controller is a component running in the cluster that implements ingress functionality and translates Kubernetes Ingress resources into AWS networking resources. Routing rules are defined in an Ingress manifest, which specifies how incoming traffic should be directed to backend Services. Based on these rules, the AWS Load Balancer Controller can automatically provision and manage AWS Application Load Balancers (ALBs), allowing multiple applications to share a single load balancer while routing requests based on hostnames or URL paths.  

For example, requests to ```onlineshop.com/orders``` and ```onlineshop.com/catalog``` can be routed to different backend services through the same ALB.  

```
                    Internet
                        |
                AWS Load Balancer 
                        |
 Ingress Controller (AWS Load Balancer Controller)
                        |
             +----------+----------+
             |                     |
        /catalog               /orders
             |                     |
    catalog-service         order-service
             |                     |
      catalog-pod             order-pod

```


## Managed Node Groups
Worker node management is simplified through Managed Node Groups. EKS can automatically provision and manage EC2 worker nodes, perform rolling updates, integrate with Auto Scaling Groups, and replace failed instances when necessary. This significantly reduces the operational effort required to maintain the cluster infrastructure.  

Different node groups can be configured for different workload requirements. For example, one node group may use general-purpose EC2 instances for standard applications, while another uses GPU-enabled instances such as NVIDIA-powered Amazon EC2 instances for machine learning, AI, or high-performance computing workloads. This allows organizations to optimize performance and costs by scheduling workloads onto the most suitable worker nodes.  

## Storage Integration 
EKS integrates directly with AWS storage services such as Amazon EBS and Amazon EFS. Applications can request persistent storage through Kubernetes ```PersistentVolumeClaims```, and EKS can automatically provision and attach the required storage resources without manual intervention.  

## Cloud Monitoring and Logging
Monitoring and logging are also simplified through integration with Amazon CloudWatch. Metrics, logs, and operational data from both Kubernetes components and applications can be collected and analyzed using AWS monitoring services.  

## Autoscaling
Finally, EKS supports automatic scaling through tools such as Cluster Autoscaler and Karpenter. As application demand increases, Kubernetes can create additional Pods. If the existing worker nodes do not have enough capacity to run those Pods, new EC2 instances can be added automatically. When demand decreases, unused Pods and nodes can be removed, helping to optimize both performance and infrastructure costs. This elasticity is one of the key advantages of running Kubernetes on a managed cloud platform. 

## Shared Responsibility in EKS
Managed Kubernetes provider like AWS manages the Kubernetes platform. The customer manages what runs on the platform. Kubernetes itself is platform agnostic, which means that the following concepts are identical on ```kubeadm```, EKS and all other Kubernetes platforms:  
- Pods
- Deployments
- ReplicaSets
- Services  
- ConfigMaps
- Secrets
- Namespaces
- Ingress  
- HPA  
- kubectl
- etc.

Like other AWS services, EKS follows a shared responsibility model. This is summarized in the following table:  

|AWS Manages	|Customer Manages|
|---------------|----------------|
|Kubernetes control plane (API Server, Scheduler, Controller Manager, etcd)	|Applications and containers|
|Control plane availability and scaling	|Kubernetes manifests (Deployments, Services, Ingresses, etc.)|
|Control plane patching and upgrades|	Container images and image security|
|Control plane security	|Application security and access control|
|AWS infrastructure, networking, and physical data centers	|Worker node configuration (unless using fully managed options such as Fargate)|
|Integration with AWS services|	Kubernetes RBAC and namespace management|
|Managed Node Group infrastructure|	Application data and backups||
|AWS-managed load balancer infrastructure|	Monitoring, logging, and alerting configuration

## Networking: LoadBalancer and Ingress
So far, we have used ClusterIP and NodePort Services, but neither provides an ideal solution for exposing applications to the internet. A ClusterIP, the default Service type in Kubernetes, provides a stable IP address for Pods, but the Service is only accessible from within the cluster. Applications running outside Kubernetes cannot directly access a ClusterIP Service.  

A NodePort Service exposes an application on a port of every worker node. Users can access the application using the node's IP address and the assigned port, but it has several drawbacks:  
- Users must know the node IP address and specify a non-standard port number
- No DNS name is created automatically
- Traffic is tied to worker node IP addresses, which may change.
- There is no built-in load balancer for distributing traffic across nodes.

To overcome these limitations, cloud providers offer the LoadBalancer Service type which automatically requests an external load balancer from the cloud provider. This approach provides external access without exposing node IP addresses through automatic integration with cloud load balancers and a DNS name provided directly by the provider.  

However, each LoadBalancer Service typically creates a separate cloud load balancer which can increase costs when many applications need external access. For this reason, Kubernetes Ingress is often used together with the AWS Load Balancer Controller, which watches for Ingress resources and automatically creates AWS Application Load Balancers (ALBs). A single AWS Application Load Balancer (ALB) can then route traffic to multiple Services:

### Example 

Onlineshop application which has two services:  
- catalog-service: onlineshop.com/catalog  
- orders-service: onlineshop.com/orders  

When a user visits: ```http://onlineshop.com/catalog``` Ingress sends the request to: catalog Service  
When a user visits: ```http://onlineshop.com/orders```  Ingress sends the request to: orders Service  
Both applications use simple ```http-echo container``` which returns back the service name.  

```
                    Internet
                        |
                AWS Load Balancer 
                        |
            Nginx Ingress Controller
                        |
             +----------+----------+
             |                     |
        /catalog               /orders
             |                     |
    catalog-service         orders-service
             |                     |
      catalog-pod             order-pod
 (http-echo container)   (http-echo container)

```

1. Install NGINX Ingress Controller.
In this example, the nginx Ingress Controller is used instead of AWS Load Balancer Controller, because it is a cloud-agnostic solution that works consistently across different Kubernetes environments, including EKS, AKS, GKE, and self-managed clusters. This reduces vendor lock-in and allows the same Ingress configuration and operational practices to be used regardless of the underlying cloud provider.

```
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/aws/deploy.yaml
namespace/ingress-nginx created
serviceaccount/ingress-nginx created
serviceaccount/ingress-nginx-admission created
role.rbac.authorization.k8s.io/ingress-nginx created
role.rbac.authorization.k8s.io/ingress-nginx-admission created
clusterrole.rbac.authorization.k8s.io/ingress-nginx created
clusterrole.rbac.authorization.k8s.io/ingress-nginx-admission created
rolebinding.rbac.authorization.k8s.io/ingress-nginx created
rolebinding.rbac.authorization.k8s.io/ingress-nginx-admission created
clusterrolebinding.rbac.authorization.k8s.io/ingress-nginx created
clusterrolebinding.rbac.authorization.k8s.io/ingress-nginx-admission created
configmap/ingress-nginx-controller created
service/ingress-nginx-controller created
service/ingress-nginx-controller-admission created
deployment.apps/ingress-nginx-controller created
job.batch/ingress-nginx-admission-create created
job.batch/ingress-nginx-admission-patch created
ingressclass.networking.k8s.io/nginx created
validatingwebhookconfiguration.admissionregistration.k8s.io/ingress-nginx-admission created

```
2. Create ```onlineshop.yaml```.  

<details>  
<summary>onlineshop.yaml</summary>   
  
```text

# -------------------------
# catalog-depplyment.yaml
# -------------------------
apiVersion: apps/v1
kind: Deployment
metadata:
  name: catalog-app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: catalog
  template:
    metadata:
      labels:
        app: catalog
    spec:
      containers:
      - name: catalog
        image: hashicorp/http-echo
        args:
        - "-text=Catalog Service"
        ports:
        - containerPort: 5678
---
# --------------------
# catalog-service.yaml
# --------------------
apiVersion: v1
kind: Service
metadata:
  name: catalog-service
spec:
  selector:
    app: catalog
  ports:
  - port: 80
    targetPort: 5678
  type: ClusterIP

---
# ----------------------
# orders-deployment.yaml
# ----------------------
apiVersion: apps/v1
kind: Deployment
metadata:
  name: orders-app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: orders
  template:
    metadata:
      labels:
        app: orders
    spec:
      containers:
      - name: orders
        image: hashicorp/http-echo
        args:
        - "-text=Orders Service"
        ports:
        - containerPort: 5678
---
# -------------------
# orders-service.yaml
# -------------------
apiVersion: v1
kind: Service
metadata:
  name: orders-service
spec:
  selector:
    app: orders
  ports:
  - port: 80
    targetPort: 5678
  type: ClusterIP

```
</details>

3. Create Inress resource:
Hostname is used to allow multiple applications to share a single load balancer and a single IP address.
```
# ------------
# ingress.yaml
# ------------
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: online-shop-ingress
spec:
  ingressClassName: nginx
  rules:
  - host: onlineshop.com
    http:
      paths:
      - path: /catalog
        pathType: Prefix
        backend:
          service:
            name: catalog-service
            port:
              number: 80

      - path: /orders
        pathType: Prefix
        backend:
          service:
            name: orders-service
            port:
              number: 80
```

4. Deploy:  
```
kubectl apply -f onlineshop.yaml
kubectl apply -f ingress.yaml
```
5. Check the outcome:  

```
kubectl get pods
NAME                           READY   STATUS    RESTARTS   AGE
catalog-app-5577647db9-966rt   1/1     Running   0          16s
catalog-app-5577647db9-szjck   1/1     Running   0          16s
orders-app-7db8f5c4d5-7r5mp    1/1     Running   0          16s
orders-app-7db8f5c4d5-86hvm    1/1     Running   0          15s

kubectl get svc
NAME              TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)   AGE
catalog-service   ClusterIP   10.100.19.151    <none>        80/TCP    23s
kubernetes        ClusterIP   10.100.0.1       <none>        443/TCP   58m
orders-service    ClusterIP   10.100.224.113   <none>        80/TCP    23s

kubectl get ingress
NAME                  CLASS   HOSTS            ADDRESS                                                                         PORTS   AGE
online-shop-ingress   nginx   onlineshop.com   a0dec1e3750c44dea805676d1714cdfb-5ba67d87c904be6c.elb.us-east-1.amazonaws.com   80      24s
```

6. Test the onlineshop application:
```
curl -H "Host: onlineshop.com" http://a0dec1e3750c44dea805676d1714cdfb-5ba67d87c904be6c.elb.us-east-1.amazonaws.com/catalog
Catalog Service

curl -H "Host: onlineshop.com" http://a0dec1e3750c44dea805676d1714cdfb-5ba67d87c904be6c.elb.us-east-1.amazonaws.com/orders
Orders Service

```
Notice: The application cannot be accessed directly through a browser using the load balancer DNS name, because the nginx Ingress Controller is configured with the hostname ```onlineshop.com```. Since no DNS record exists that maps ```onlineshop.com``` to the load balancer address, the browser sends a different Host header than expected, causing the Ingress Controller to return a ```404 Not Found``` response.
