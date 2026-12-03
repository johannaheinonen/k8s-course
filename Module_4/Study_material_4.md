# Day-2 Operations: Operating Applications in Kubernetes

Once an application has been deployed, Kubernetes administrators must monitor its health, scale it according to demand, deploy updates safely, recover from failures, and troubleshoot operational issues. These activities are collectively known as Day-2 Operations.  

## Horizontal Pod Autoscaler (HPA) 
Horizontal Pod Autoscaler (HPA) automatically adjusts the number of pod replicas based on observed resource utilization, helping applications respond to changing workloads. The HPA commonly uses CPU and memory metrics to determine when to scale pods up or down.  

### Resource monitoring for HPA: Metrics Server  
Metrics Server is a lightweight Kubernetes component that collects basic resource metrics like CPU and memory utilization from nodes and pods. These metrics are consumed by Kubernetes components such as the Horizontal Pod Autoscaler (HPA), which can automatically scale workloads based on resource usage. In a standard kubeadm cluster, Metrics Server must be installed separately.  

```
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

serviceaccount/metrics-server created
clusterrole.rbac.authorization.k8s.io/system:aggregated-metrics-reader created
clusterrole.rbac.authorization.k8s.io/system:metrics-server created
rolebinding.rbac.authorization.k8s.io/metrics-server-auth-reader created
clusterrolebinding.rbac.authorization.k8s.io/metrics-server:system:auth-delegator created
clusterrolebinding.rbac.authorization.k8s.io/system:metrics-server created
service/metrics-server created
deployment.apps/metrics-server created
apiservice.apiregistration.k8s.io/v1beta1.metrics.k8s.io created
```
In ```kubeadm``` based clusters the Metrics server does not always start automatically:  
```
kubectl get pods -n kube-system
NAME                                       READY   STATUS    RESTARTS      AGE
...
metrics-server-6694d85c44-kjfbb            0/1     Running   0             4m
```
From the logs it can be seen  
```
kubectl logs -n kube-system deployment/metrics-server
...
tls: failed to verify certificate: x509: cannot validate certificate
for 172.31.x.x because it doesn't contain any IP SANs
```
Metrics Server connects to the kubelet running on each node to collect CPU and memory metrics. It is attempting to connect using the node's private IP address (172.31.x.x), but the kubelet's TLS certificate was created without that IP address in its Subject Alternative Name (SAN) list and therefore the TLS-validation fails. In the lab environments this is often resolved using ```--kubelet-insecure-tls```, while production environments should use properly configured certificates.

```
export EDITOR=nano
kubectl edit deployment metrics-server -n kube-system
...
spec:
      containers:
      - args:
        - --cert-dir=/tmp
        - --secure-port=10250
        - --kubelet-preferred-address-types=InternalIP,ExternalIP,Hostname
        - --kubelet-use-node-status-port
        - --metric-resolution=15s
        - --kubelet-insecure-tls
...
```
The changes can be verified:  
```
kubectl get deployment metrics-server -n kube-system -o yaml | grep insecure
- --kubelet-insecure-tls

kubectl get pods -n kube-system
NAME                                       READY   STATUS    RESTARTS       AGE
...
metrics-server-76558b4bb9-v6xkm            1/1     Running   0              81s
```
Usually Kubernetes automatically rolls out a new pod, but it is also possible to force it: ```kubectl rollout restart deployment metrics-server -n kube-system```

When up and running the metrics server powers the following commands: 
```
kubectl top nodes
NAME               CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)
ip-172-31-18-76    107m         5%       1762Mi          22%
ip-172-31-21-204   274m         13%      2247Mi          29%

kubectl top pods
NAME                           CPU(cores)   MEMORY(bytes)
weather-api-67548f5694-6kvrh   1m           6Mi
weather-api-67548f5694-864tg   0m           6Mi
weather-ui-6bb65bbfb7-29qph    1m           14Mi
weather-ui-6bb65bbfb7-d9khc    1m           56Mi
weather-ui-6bb65bbfb7-ltvjp    1m           55Mi
```
In a typical Kubernetes deployment, several components work together to provide automatic scaling. A Deployment manages the application lifecycle and defines the desired state of the application. The Deployment creates and manages a ReplicaSet, which ensures that the specified number of pod replicas are running at all times.   

The Metrics Server collects resource usage information, such as CPU and memory utilization, from pods and nodes. The HPA continuously evaluates these metrics and automatically updates the number of replicas defined by the Deployment. The ReplicaSet then creates or removes pods as needed to match the new desired replica count.

### HPA Example

In this example, Kubernetes Deployment, Service, and Horizontal Pod Autoscaler (HPA) resources are created and deployed. The Deployment runs an nginx web server, the Service provides network access to the application, and the HPA automatically scales the number of pod replicas based on CPU utilization. For CPU-based autoscaling to function correctly, the Deployment must define CPU resource requests (and typically limits) for its containers, as the HPA calculates utilization relative to the configured CPU requests.

<details>
<summary>HPA example </summary>

```text

# -------------------------
# hpa-deployment.yaml
# -------------------------
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hpa
spec:
  replicas: 1
  selector:
    matchLabels:
      app: hpa
  template:
    metadata:
      labels:
        app: hpa
    spec:
      containers:
        - name: nginx
          image: nginx:latest
          ports:
            - containerPort: 80
          resources:
            requests:
              cpu: 100m
            limits:
              cpu: 300m

---
# -------------------------
# hpa-service.yaml
# -------------------------
apiVersion: v1
kind: Service
metadata:
  name: hpa
spec:
  selector:
    app: hpa
  ports:
    - port: 80
      targetPort: 80
  type: ClusterIP

---
# --------
# hpa.yaml
# --------
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: hpa
  minReplicas: 1
  maxReplicas: 5
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 10

kubectl apply -f hpa-example.yaml
deployment.apps/hpa created
service/hpa unchanged
horizontalpodautoscaler.autoscaling/hpa created
```
</details>

To verify that the Horizontal Pod Autoscaler (HPA) is properly configured and the Metrics Server is running, run the following commands:
```
kubectl get pods
NAME                   READY   STATUS    RESTARTS   AGE
hpa-5cb54f55df-8fmkn   1/1     Running   0          16s

kubectl get hpa
NAME   REFERENCE        TARGETS       MINPODS   MAXPODS   REPLICAS   AGE
hpa    Deployment/hpa   cpu: 0%/10%   1         5         1          30s

kubectl get deployment metrics-server -n kube-system
NAME             READY   UP-TO-DATE   AVAILABLE   AGE
metrics-server   1/1     1            1           5d8h
```
To test the HPA, run a temporary BusyBox Pod that continuously loops wget requests against the nginx Service, and watch the HPA to scale Pods up/down.     

```
kubectl run load-generator --image=busybox --restart=Never -it -- sh
All commands and output from this session will be recorded in container logs, including credentials and sensitive information passed through the command prompt.
If you don't see a command prompt, try pressing enter.
/ #
/ # while true; do wget -q -O- http://hpa; done
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
<style>
html { color-scheme: light dark; }
body { width: 35em; margin: 0 auto;
font-family: Tahoma, Verdana, Arial, sans-serif; }
</style>
</head>
<body>
<h1>Welcome to nginx!</h1>
<p>If you see this page, nginx is successfully installed and working.
Further configuration is required for the web server, reverse proxy,
API gateway, load balancer, content cache, or other features.</p>
...
</body>
</html>
```
Monitor the HPA's behavior in real time from a second terminal session and run:
```
kubectl get hpa -w
NAME   REFERENCE        TARGETS       MINPODS   MAXPODS   REPLICAS   AGE
hpa    Deployment/hpa   cpu: 0%/10%   1         5         1          16m
hpa    Deployment/hpa   cpu: 22%/10%   1         5         1          16m
hpa    Deployment/hpa   cpu: 67%/10%   1         5         3          16m
hpa    Deployment/hpa   cpu: 23%/10%   1         5         5          17m
hpa    Deployment/hpa   cpu: 15%/10%   1         5         5          17m
hpa    Deployment/hpa   cpu: 9%/10%    1         5         5          17m
hpa    Deployment/hpa   cpu: 0%/10%    1         5         5          17m
...
hpa    Deployment/hpa   cpu: 0%/10%   1         5         1          22m
hpa    Deployment/hpa   cpu: 29%/10%   1         5         1          23m
hpa    Deployment/hpa   cpu: 3%/10%    1         5         3          23m
hpa    Deployment/hpa   cpu: 3%/10%    1         5         3          24m
hpa    Deployment/hpa   cpu: 0%/10%    1         5         3          24m

```

## Rolling update

Instead of shutting down all running Pods at once (which would take your app offline), Kubernetes updates them in small batches - spinning up a new Pod, waiting until it is healthy and ready to take traffic, and only then terminating an old Pod. This is automatic procedure and the default deployment strategy in Kubernetes. The moment a Deployment's Pod template is updated for example by changing the container image version, Kubernetes automatically starts and manages the rolling update. If a new Pod fails to start or fails its readiness check, Kubernetes automatically pauses the rollout so remaining old Pods keep serving users.  

**Rollback** means reverting the deployment back to an earlier, known-good version (revision) when a new release introduces bugs or fails to start. Kubernetes saves a revision history of Deployment's previous configurations (via underlying ReplicaSets). By default rollbacks are manual, though Kubernetes automatically halts a broken rollout to protect the app. When the administrator starts a rollback (```kubectl rollout undo```) Kubernetes performs a rolling update in reverse - gradually spinning up Pods using the old working configuration and terminating the broken Pods, again with zero downtime.  

Example:  

1. Create a Deployment (v1), start an nginx Deployment with 3 replicas running version 1.24:  

```
kubectl create deployment web --image=nginx:1.24 --replicas=3

kubectl get pods
NAME                   READY   STATUS    RESTARTS   AGE
web-679d6cfd87-95kpp   1/1     Running   0          3s
web-679d6cfd87-gm7tp   1/1     Running   0          3s
web-679d6cfd87-v6vqc   1/1     Running   0          3s
```
2. Perform a Rolling Update (v1 → v2) by updating the container image to ```nginx:1.25``` with command ```kubectl set image deployment/web nginx=nginx:1.25``` and watch the rollout happen step by step:  
```
kubectl rollout status deployment/web
Waiting for deployment "web" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "web" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "web" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "web" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "web" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "web" rollout to finish: 1 old replicas are pending termination...
deployment "web" successfully rolled out
```
With command  ```kubectl get pods -w``` it is possible to watch Kubernetes spin up new Pods before terminating the old ones. To verify the new image is active:
```
kubectl describe deployment web | grep Image
Image:         nginx:1.25
```
3. Simulate a Broken Update (v2 → Broken v3) by updating the image to a version that does not exist (e.g. nginx:99.99):  
```
kubectl set image deployment/web nginx=nginx:99.99

kubectl get pods
NAME                   READY   STATUS             RESTARTS   AGE
web-7bfb4bc78d-btgs6   1/1     Running            0          10m
web-7bfb4bc78d-vhrjx   1/1     Running            0          10m
web-7bfb4bc78d-xwvkp   1/1     Running            0          10m
web-7ccb4768bd-cxjhc   0/1     ImagePullBackOff   0          10s2

kubectl get pods
NAME                   READY   STATUS         RESTARTS   AGE
web-7bfb4bc78d-btgs6   1/1     Running        0          11m
web-7bfb4bc78d-vhrjx   1/1     Running        0          12m
web-7bfb4bc78d-xwvkp   1/1     Running        0          12m
web-7ccb4768bd-cxjhc   0/1     ErrImagePull   0          2m2s
```
One new Pod is stuck in ImagePullBackOff or ErrImagePull, while the older 1.25 Pods stay running and keep the application online.  

4. Perform a Rollback (broken v3 → v2): undo the bad update and revert back to the previous working version (nginx:1.25):
```
kubectl rollout undo deployment/web
deployment.apps/web rolled back

kubectl get pods
NAME                   READY   STATUS    RESTARTS   AGE
web-7bfb4bc78d-btgs6   1/1     Running   0          15m
web-7bfb4bc78d-vhrjx   1/1     Running   0          15m
web-7bfb4bc78d-xwvkp   1/1     Running   0          15m

kubectl rollout status deployment/web
deployment "web" successfully rolled out

```
