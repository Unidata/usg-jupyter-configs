let release = "dask-operator"
let namespace = "dask-operator"

(helm upgrade --install $release dask/dask-kubernetes-operator
  --namespace $namespace
  --create-namespace
  --version 2026.3.0
  --wait
  --timeout 10m
)
