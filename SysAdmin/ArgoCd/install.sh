#!/bin/bash
set -e

########################################
# ft_transcendence - Argo CD Installer
# Kubernetes (k3s) - Projet 42
########################################

NAMESPACE="argocd"
HOST="argocd.192.168.1.39.nip.io"
KUBECONFIG="/etc/rancher/k3s/k3s.yaml"

export KUBECONFIG

echo "🚀 Installation d'Argo CD..."

############################
# Vérification root
############################
if [ "$EUID" -ne 0 ]; then
  echo "❌ Ce script doit être exécuté en root"
  exit 1
fi

############################
# Création du namespace
############################
echo "📦 Création du namespace ${NAMESPACE}..."
kubectl create namespace ${NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -

############################
# Installation d’Argo CD
############################
echo "⬇️ Déploiement des manifests officiels..."
kubectl apply -n ${NAMESPACE} \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

############################
# Attente du déploiement
############################
echo "⏳ Attente du démarrage d'Argo CD..."
kubectl wait --for=condition=available \
  deployment/argocd-server \
  -n ${NAMESPACE} \
  --timeout=300s

############################
# Désactivation du TLS interne (pour Ingress NGINX)
############################
echo "⚙️ Configuration du serveur Argo CD..."
kubectl patch configmap argocd-cmd-params-cm \
  -n ${NAMESPACE} \
  --type merge \
  -p '{"data":{"server.insecure":"true"}}'

kubectl rollout restart deployment argocd-server -n ${NAMESPACE}

############################
# Récupération du mot de passe admin
############################
echo "🔑 Récupération du mot de passe admin..."
ARGOCD_PASSWORD=$(kubectl -n ${NAMESPACE} \
  get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 --decode)

echo ""
echo "✅ Argo CD installé avec succès !"
echo "=========================================="
echo "🌐 URL : https://${HOST}"
echo "👤 Utilisateur : admin"
echo "🔑 Mot de passe : ${ARGOCD_PASSWORD}"
echo "=========================================="