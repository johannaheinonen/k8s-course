# Kubernetes Installation (unmanaged)

__The target__: Install a Kubernetes cluster on two Amazon EC2 instances using __kubeadm__, the official Kubernetes tool for bootstrapping and managing Kubernetes clusters.  

__Prerequisites__: A Linux workstation with the required tools installed and configured, including Terraform, kubectl, the AWS CLI, and SSH access.  

__Steps__:  
1. Use terraform (terraform/main.tf) to create two EC2 instances (one controller node and one worker node) and a security group. In the **workstation**:
- Create a new directory for terraform files: ```mkdir terraform```
- Go to this directory: ```cd terraform```  
- Open the Nano editor: ```nano ~/terraform/main.tf```
- Copy the contents of the ```main.tf``` into the editor, save the file and exit nano.  
- Run the following commands:
```
terraform init
terraform plan
terraform apply
```
   
2. ```ssh``` to the **controller node** EC2 and do the following:  
- Open Nano editor: ```nano k8s-controller.sh```
- Copy the contents of the ```k8s-controller.sh``` script into the editor and update the variable ```NODE_IP="<Controller Node private IP-address>"```
- Save the file and exit nano.
- Make the script executable: ```chmod +x k8s-controller.sh```   
- Run the script: ```./k8s-controller.sh```
- Wait for the installation to complete and the controller node to become ready. To verify the node status, run the following command on the controller node:
```
kubectl  get nodes

NAME             STATUS   ROLES           AGE   VERSION
ip-172-31-14-7   Ready    control-plane   41m   v1.37.0
```
In Kubernetes cluster all worker nodes need to be joined to the controller. This is done with join-command:  ```sudo kubeadm token create --print-join-command```  which gives the output:
```
sudo kubeadm join <Controller node IP-address>:6443 \  
  --token abcdef.1234567890123456 \
  --discovery-token-ca-cert-hash sha256:xxxxxxxx
```
copy this command, it is later run in the worker node.  

3. ```ssh``` to the **worker node** EC2 and do the following:  
- open nano editor: ```nano k8s-worker.sh```  
- copy the contents of ```k8s-worker.sh``` script into the editor and update the variables ```NODE_IP="<Worker Node private IP-address>"``` and ```CONTROL_PLANE_IP="<Controller Node private IP-address>"```  
- Save the file and exit nano.  
- Make the script executable: ```chmod +x k8s-worker.sh```  
- run the script: ```./k8s-worker.sh```  
- run the above generated ```kubeadm join``` command. After this the output of ```kubectl  get nodes``` should show two nodes in state ```ready```.  

4. The Kubernetes cluster is now installed. In controller node check that the nodes and pods are all ```running```:
```
kubectl get nodes
kubectl get pods -A
```
5. In order to use ```kubectl``` from the workstation, copy the ```~/.kube/config``` file from the controller node to the workstation. (Instructions in the workstation folder)  

