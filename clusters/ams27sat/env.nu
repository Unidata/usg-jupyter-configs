# FILE: env.nu
# Configuration for jupyterhub cluster deployment
# Anything with a "SET ME!" comment *must* be set

$env.jupyterhub.cluster = {
  # https://github.com/zonca/jupyterhub-deploy-kubernetes-jetstream/issues/104
  template: "unidata-ubuntu2204-k8s1.36.1-20261215",
  master: {count: 1, flavor: "m3.quad"},
  worker: {count: 1, flavor: "m3.quad"},
  autoscaling: "true",
  name: "ams27sat",
}

$env.jupyterhub.nodegroup = {
  name: "mediums",
  flavor: "m3.medium",
  autoscaling: true,
  max_nodes: 25
}

$env.jupyterhub.zone = "ees220002.projects.jetstream-cloud.org."

$env.jupyterhub.shared_volume = {
  user_quota: 10, # Storage per user
  home_size: 300, # Total size of home dir volume, accounting for all users; In GB; if this is left null, users will not have persistent storage
  data_size: 20, # Total size of /share mount, in GB; if this is left null, no additional storage is allocated for shared data
  values_path: "./shared-user-volume/values-nfs.yaml",
  pv_path: "./shared-user-volume/pv.yaml",
  pvc_path: "./shared-user-volume/pvc.yaml",
  job_path: "./shared-user-volume/init-shared-dir.yaml"
}

# Secrets for Dockerhub authentication, JupyterHub, and authentication secrets
$env.jupyterhub.dockerhub = "./jhub/dockerhub.yaml"
$env.jupyterhub.secrets = "./jhub/secrets.yaml"
$env.jupyterhub.authentication = "./jhub/authentication.yaml"

# Used to create jhub's values.yaml
$env.jupyterhub.jhub = {
  values_path: ./jhub/values.yaml,
  admins: ["jasonapke","wagnertim"],
  image_name: null, # String: Defaults to unidata/$env.jupyterhub.cluster.name if kept `null` here
  image_tag: "2026Dec28_224149_fd9f", # String: SET ME!
  git_repos: [
    {
      server: null,
      user: "JasonApke",
      repo: "SATMOC_AMS_2027_Short_Course",
      branch: null,
      dest_dir: null
    },
  ],
  cpu: {guarantee: 2, limit: 3}
  memory: {guarantee: "8G", limit: "12G"}
  # Set AMS27SAT_PREWARM=1 during generation before the workshop.
  # Regenerate and apply without it after login to release spare capacity.
  user_placeholders: (if ($env.AMS27SAT_PREWARM? == "1") { 30 } else { 4 })
  desired_profiles: ["Standard"]
  default_profile: "Standard"
}
