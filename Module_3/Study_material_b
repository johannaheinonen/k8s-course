# Storage and State in Kubernetes: From Ephemeral Pods to Persistent Storage

## Disposable Pods and Ephemeral Storage in Deployments

In Kubernetes, Pods created by a Deployment are designed to be **disposable**, which means any data saved directly inside a Pod is temporary (ephemeral). If the Pod crashes, gets deleted, or is replaced during an update, Kubernetes does not try to rescue that old Pod. Instead, it spins up a brand-new clone from the original image, and any data saved inside it disappears.  
A Deployment is the standard way to run **stateless applications** such as web servers, APIs and frontends in Kubernetes. A request arrives, gets processed, and leaves, allowing any available Pod to handle the next request without needing to remember past interactions.  

**Example:**  
1. Launch a Deployment with a Debian 13 container.   

```
# -------------------------
# notes-deployment.yaml
# -------------------------
apiVersion: apps/v1
kind: Deployment
metadata:
  name: notes-app
spec:
  replicas: 1
  selector:
    matchLabels:
      app: notes-app
  template:
    metadata:
      labels:
        app: notes-app
    spec:
      containers:
      - name: debian
        image: debian:13
        command:
        - sleep
        - infinity
```
Apply: ```kubectl apply -f notes-deployment.yaml```   

2. Access the running Pod     

```
kubectl get pods
NAME                           READY   STATUS    RESTARTS       AGE
...
notes-app-5bf56bd6cc-9k6kd     1/1     Running   0              7m10s


kubectl exec -it notes-app-5bf56bd6cc-9k6kd -- bash
root@notes-app-5bf56bd6cc-9k6kd:/#
```
3. Create a local directory and file.  

```
mkdir /notes
echo  "Here are my k8s course notes" > /notes/notes.txt
more /notes/notes.txt
exit
```
4. Delete the Pod to trigger a replacement.  

```
kubectl delete pod notes-app-5bf56bd6cc-9k6kd

kubectl get pods
NAME                           READY   STATUS        RESTARTS       AGE
...
notes-app-5bf56bd6cc-9k6kd     1/1     Terminating   0              11m
...

kubectl get pods
NAME                           READY   STATUS    RESTARTS       AGE
...
notes-app-5bf56bd6cc-vk9bk     1/1     Running   0              54s
...
```

5. Verify that the file has disappeared in the new Pod.  
 
```
kubectl exec -it notes-app-5bf56bd6cc-vk9bk -- bash

root@notes-app-5bf56bd6cc-vk9bk:/# ls /notes
ls: cannot access '/notes': No such file or directory
root@notes-app-5bf56bd6cc-vk9bk:/# cat /notes/my-notes.txt
cat: /notes/my-notes.txt: No such file or directory
```

## Managing Data in Stateless Deployments: ConfigMaps, Secrets, and External Storage  

Even though a Deployment is stateless, it still interacts with data - it only keeps the persistent data outside the Pod's local filesystem so Pods remain disposable. For example   
- **Application & user data** can be sent over the network to external services, such as managed databases or object storage (like AWS S3).     
- **Configuration & credentials** are often stored as Kubernetes objects called ConfigMaps & Secrets and injected into the Pod at startup as environment variables or mounted virtual files.

Kubernetes **ConfigMap** is an object that stores **non-sensitive** configuration data and makes it available to containers as environment variables or files, allowing applications to be configured without rebuilding their container images.   

For **confidential** data such as passwords, API keys, tokens, and certificates, Kubernetes uses a **Secret**. A Secret is similar to a ConfigMap, but it is specifically designed for storing sensitive information. Pods can use Secrets in the same ways as ConfigMapss but Kubernetes treats Secrets differently. For example, access to Secrets can be restricted using Role-Based Access Control (RBAC), and Secrets can be integrated with external secret management solutions such as HashiCorp Vault or AWS Secrets Manager.

By separating configuration and persistent state (data) from the container itself, any Pod in a Deployment can crash, restart, or scale without losing data.  

### External Storage: S3

In this example, the Amazon S3 bucket **k8s-test-bucket-123** is used for persistent data storage. The **amazon/aws-cli** container image is selected because it includes the AWS CLI by default, allowing the Pod to interact directly with Amazon S3.  

1. First a Kubernetes Secret is created to store the AWS credentials used to access S3. This eliminates the need to hardcode the credentials in the Deployment manifest.  
```
kubectl create secret generic aws-s3-creds \
  --from-literal=AWS_ACCESS_KEY_ID=<YOUR_ACCESS_KEY> \
  --from-literal=AWS_SECRET_ACCESS_KEY=<YOUR_SECRET_KEY> \
  --from-literal=AWS_DEFAULT_REGION=<YOUR_REGION> \
  --from-literal=AWS_SESSION_TOKEN=<YOUR_SESSION_TOKEN>
```

2. Deploy the Pod with the Secret injected:  
```
# ------------------------
# notes-s3-deployment.yaml
# ------------------------
apiVersion: apps/v1
kind: Deployment
metadata:
  name: notes-app
spec:
  replicas: 1
  selector:
    matchLabels:
      app: notes-app
  template:
    metadata:
      labels:
        app: notes-app
    spec:
      containers:
      - name: aws-cli
        image: amazon/aws-cli
        command: ["sleep", "infinity"]
        envFrom:
        - secretRef:
            name: aws-s3-creds


kubectl apply -f notes-s3-deployment.yaml
```

3. Find the running Pod name and open a shell session inside it:  
```
kubectl get pods
NAME                           READY   STATUS    RESTARTS      AGE
...
notes-app-db587d8c-hr7rw       1/1     Running   0             60s
...

kubectl exec -it notes-app-db587d8c-hr7rw -- bash
bash-5.2#

```
Inside the Pod, create a local file and upload it to S3 bucket:  
```
bash-5.2# pwd
/aws
bash-5.2# mkdir notes
bash-5.2# echo "Saved safely in S3!" > /aws/notes/notes.txt
bash-5.2# cat notes/notes.txt
Saved safely in S3!

# Upload to S3 bucket: 
bash-5.2# aws s3 cp /aws/notes/notes.txt s3://k8s-test-bucket-123/notes.txt
upload: notes/notes.txt to s3://k8s-test-bucket-123/notes.txt

# Check the contents of the S3 bucket: 
bash-5.2# aws s3 ls s3://k8s-test-bucket-123
2026-12-02 07:24:06         20 notes.txt

```
4. Delete the Pod to simulate a crash or restart:  
```
kubectl delete pod notes-app-db587d8c-hr7rw
pod "notes-app-db587d8c-hr7rw" deleted from default namespace
```
Wait a few seconds for the Deployment to spin up a replacement Pod, then log into the new Pod:  
```
kubectl get pods
NAME                           READY   STATUS    RESTARTS      AGE
...
notes-app-db587d8c-xnz7x       1/1     Running   0             40s

kubectl exec -it notes-app-db587d8c-xnz7x -- bash
bash-5.2#
```
While the local ```/aws/notes``` directory has disappeared, the data remains safely stored in Amazon S3:  
```
bash-5.2# pwd
/aws
bash-5.2# ls /aws/notes
ls: cannot access '/aws/notes': No such file or directory


# External data in S3 survived and can be copied to the Pod:
bash-5.2# aws s3 ls s3://k8s-test-bucket-123
2026-12-02 07:24:06         20 notes.txt

bash-5.2# aws s3 cp s3://k8s-test-bucket-123/notes.txt /aws/notes/notes.txt
download: s3://k8s-test-bucket-123/notes.txt to notes/notes.txt

bash-5.2# pwd
/aws
bash-5.2# ls notes/
notes.txt
bash-5.2# cat notes/notes.txt
Saved safely in S3!

```
**Note:** In a production environment, data is typically accessed directly through an AWS SDK rather than being copied manually between local storage and S3. The application reads and writes data to Amazon S3 in real time, ensuring that Pods can be restarted or scaled automatically without affecting data availability or persistence.   


### ConfigMap Example
 
A ConfigMap can be used to store web page content separately from the container image. For example, an Nginx web server can use a ConfigMap to provide files such as ```index.html```. This makes it possible to update the web page content without rebuilding the container image or modifying the application code.   

1. Deploy the standard nginx container and expose it through a NodePort Service. When accessed, it displays the default Nginx welcome page.  

```
# -------------------------
# nginx-deployment.yaml
# -------------------------
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hello-web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: hello-web
  template:
    metadata:
      labels:
        app: hello-web
    spec:
      containers:
      - name: nginx
        image: nginx
        ports:
        - containerPort: 80

# -------------------------
# nginx-service.yaml
# -------------------------
apiVersion: v1
kind: Service
metadata:
  name: hello-web
spec:
  type: NodePort
  selector:
    app: hello-web
  ports:
  - port: 80
    targetPort: 80
    nodePort: 30081

```
Apply these:  ```kubectl apply -f nginx-deployment.yaml``` and ```kubectl apply -f nginx-service.yaml```  

Test with curl ```curl http://<Node-ip-address>:30081``` or open the browser and use the public IP-address of any cluster node: ```http://<Public-IP-address>:30081```  



<img src="../pictures/nginx-default-page.png" width="1000">




2. Create a ConfigMap that contains a new index.html file:

```
# -------------------------
# nginx-configmap.yaml
# -------------------------
apiVersion: v1
kind: ConfigMap
metadata:
  name: hello-page
data:
  index.html: |
    Hello from Kubernetes
```
Apply:  ```kubectl apply -f nginx-configmap.yaml```  

3. Modify the nginx-deployment.yaml to use the ConfigMap:  
```
# -------------------------
# nginx-deployment.yaml
# -------------------------
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hello-web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: hello-web
  template:
    metadata:
      labels:
        app: hello-web
    spec:
      containers:
      - name: nginx
        image: nginx
        ports:
        - containerPort: 80
        volumeMounts:
        - name: web-content
          mountPath: /usr/share/nginx/html
      volumes:
      - name: web-content
        configMap:
          name: hello-page
```
Apply the updated deployment and restart it:    
```
kubectl apply -f nginx-deployment.yaml
kubectl rollout restart deployment hello-web
```

<img src="../pictures/nginx-hello-from-k8s.png" width="500">



## Peristent Storage in Kubernetes
Unlike stateless web apps that push data out to external services like S3, **databases** such as MySQL or MongoDB are **stateful applications** because they must store, update, and persist data directly on disk across restarts.  

In Kubernetes, databases and other stateful workloads are managed using a **StatefulSet** instead of a Deployment. While a Deployment treats Pods as interchangeable clones, a StatefulSet gives for each Pod:  
- Dedicated, persistent storage through **PersistentVolumeClaims** (PVCs). Each Pod gets its own private storage volume that survives crashes and reattaches to the exact same Pod if rescheduled.
- Stable network identity. Pods receive predictable, ordinal names like db-0, db-1, db-2 and fixed DNS addresses so database nodes can reliably find each other and replicate data.
- Ordered startup and scaling. Pods are created, updated, and deleted sequentially one at a time to prevent data corruption and maintain cluster stability.  
