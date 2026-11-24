CLÚSTER KUBERNETES CON KUBEADM - ENTORNO
=========================================

Requisitos del equipo anfitrión
- VirtualBox 7.x
- Vagrant 2.4 o superior
- 6 GB de RAM libres y unos 15 GB de disco
- Conexión a Internet (se descargan la box, los paquetes y las imágenes)

Topología
- k8s-master   192.168.56.10  (plano de control)
- k8s-worker1  192.168.56.11
- k8s-worker2  192.168.56.12
- Kubernetes v1.36, containerd, CNI Flannel (10.244.0.0/16), metrics-server

Puesta en marcha (desde esta carpeta)
1. vagrant up                 (tarda 10-15 minutos; crea máster -> worker1 -> worker2)
2. vagrant ssh k8s-master
3. kubectl get nodes -o wide  (los 3 nodos deben aparecer en estado Ready)

Despliegue de la aplicación (dentro del máster)
  kubectl apply -f /vagrant/manifests/app.yaml
  kubectl apply -f /vagrant/manifests/hpa.yaml
  curl http://192.168.56.11:30080      -> debe responder "OK!"

Otros comandos
  vagrant halt                 apagar las VMs
  vagrant destroy -f           borrar las VMs

Nota: si se editan los scripts en Windows, deben guardarse con finales de línea LF (no CRLF).
