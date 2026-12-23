# TODO
# [x] Storage
#     [-] Standard jupyterhub-home-nfs shared storage
#     [x] Shared drive option
# [ ] startup commands
#     [x] Ensure we can set 0 or multiple gitpuller commands
#     [ ] Ensure that the config created by this even *works*
# [x] imagePullSecret
#     Read from the env, or even a file?
#     * Maybe this can be the only copy-paste-able thing?
# [x] singleuser.resources
# [x] Move constants and options to env.nu file...

####################
# Load from env.nu file
####################

source env.nu

let zone = $env.jupyterhub.zone

let jhub = $env.jupyterhub.jhub

# Unique to each JHub
let cluster_name = $env.jupyterhub.cluster.name
let image_name = $jhub.image_name | default $"unidata/($env.jupyterhub.cluster.name)"
let image_tag = $jhub.image_tag
let git_repos = ($jhub.git_repos? | default [])

let user_placeholders = if ($jhub.user_placeholders | describe) != nothing {
  $jhub.user_placeholders
} else { 0 }

# `Persistent storage per user` is enabled if a home_size value is set
let persistent_storage_enabled = $env.jupyterhub.shared_volume.home_size != null
# `/share` mount is enabled if a data_size value is set
let shared_data_enabled = $env.jupyterhub.shared_volume.data_size != null

####################
# Derived from Options
####################

let domain = $"($cluster_name).($zone | str trim -r -c ".")"

let volumes = if $persistent_storage_enabled or $shared_data_enabled {
  [{
    name: "home-nfs",
    persistentVolumeClaim: {claimName: "home-nfs"},
  }]
} else { [] }

let volume_mounts = []
| if $persistent_storage_enabled {
  $in | append {
    name: "home-nfs",
    mountPath: "/home/jovyan",
    subPath: "{username}"
  }
} else { $in }
| if $shared_data_enabled {
  $in | append {
    name: "home-nfs",
    mountPath: "/share",
    subPath: "_shared"
  } 
} else { $in }

let resources = {
  storage: {
    type: none,
    extraVolumes: $volumes,
    extraVolumeMounts: $volume_mounts
  }
  memory: {guarantee: "13G", limit: "16G"},
  cpu: {guarantee: 3.25, limit: 4}
}

let profileList = [
  {
    default: true
    display_name: "Standard"
    description: "Up to 2 vCPUs and 8 GiB RAM"
    kubespawner_override: {
      mem_guarantee: 6.25G
      mem_limit: 8G
      cpu_guarantee: 1.5 
      cpu_limit: 2
      node_selector: { capi.stackhpc.com/node-group: mediums }
    }
  }
]

let gitpuller = $git_repos
| each {|r|
    let server = if server in $r {$r.server} else {"https://github.com" };
    let branch = if branch in $r {$r.branch} else {"main"};
    let dest_dir = if dest_dir in $r {$r.dest_dir} else {$r.repo};
    $r
    | default "https://github.com" server
    | default "main" branch
    | default $in.repo dest_dir
    | $"gitpuller ($in.server)/($in.user)/($in.repo) ($in.branch) ($in.dest_dir);"
  }

let commands = [
  "bash"
  "-c"
  ([
  # To keep appropriate permissions on ssh keys
  'dir="/home/jovyan/.ssh"; [ -d $dir ] && { chmod 700 $dir && chmod -f 600 $dir/* && chmod -f 644 $dir/*.pub; } || true;'
  # Useful files
  'cp -t /home/jovyan /Acknowledgements.ipynb \'
  '  /update_material.ipynb /additional_kernels.ipynb;'
  # gitpuller
  ...$gitpuller
  # default kernel
  'python /default_kernel.py $DEFAULT_ENV_NAME /home/jovyan;'
  # config files
  '[[ -f $HOME/.bashrc ]] || cp /etc/skel/.bashrc $HOME/;'
  '[[ -f $HOME/.profile ]] || cp /etc/skel/.profile $HOME/;'
  '[[ -f $HOME/.bash_logout ]] || cp /etc/skel/.bash_logout $HOME/;'
  '[[ -f $HOME/.condarc ]] || cp /.condarc $HOME/;'
  # Symlinks
  '[ -d "/share" ] && [ ! -L ~/share ] && ln -s /share ~/share || true;'
  ''
  ] | str join "\n")
]


####################
# Create values.yaml
####################

let hub = {
  config: {
    Spawner: {http_timeout: 120}
  }
}

let proxy = {
  service: {
    type: "ClusterIP"
  }
}

let ingress = {
  enabled: true,
  ingressClassName: "traefik",
  annotations: {
    "cert-manager.io/cluster-issuer": "letsencrypt",
    "traefik.ingress.kubernetes.io/middlewares.limit.buffering.maxRequestBodyBytes": "500000000"
  },
  hosts: [ $domain ],
  tls: [{
    hosts: [ $domain ],
    secretName: "certmanager-tls-jupyterhub"
  }]
}

let scheduling = {
  corePods: {
    tolerations: [
      { key: "hub.jupyter.org/dedicated"
        operator: "Equal"
        value: "core"
        effect: "NoSchedule"
      }
      {
        key: "hub.jupyter.org_dedicated"
        operator: "Equal"
        value: "core"
        effect: "NoSchedule"
      }
    ],
    nodeAffinity: {
      matchNodePurpose: "require"
    }
  }
  podPriority: { enabled: true }
  userPlaceholder: { replicas: $user_placeholders }
}

let singleuser = {
  nodeSelector: { "capi.stackhpc.com/node-group": mediums },
  extraEnv: {
    "NBGITPULLER_DEPTH": "0"
  },
  startTimeout: 600,
  ...$resources,
  defaultUrl: "/lab",
  image: {
    name: $image_name,
    tag: $image_tag
  }
  lifecycleHooks: { postStart: { exec: { command: $commands}}},
  profileList: $profileList
}

{
  hub: $hub,
  proxy: $proxy
  ingress: $ingress,
  scheduling: $scheduling,
  singleuser: $singleuser
}
| to yaml
| save -f $env.jupyterhub.jhub.values_path


# def "create jhub values" [] {
#   
# }
