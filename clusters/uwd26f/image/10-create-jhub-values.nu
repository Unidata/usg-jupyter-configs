####################
# Load from env.nu file
####################

source env.nu

let zone = $env.jupyterhub.zone

let jhub = $env.jupyterhub.jhub

# Unique to each JHub
let jhub_admins = $jhub.admins
let cluster_name = $env.jupyterhub.cluster.name
let image_name = $jhub.image_name | default $"unidata/($env.jupyterhub.cluster.name)"
let image_tag = $jhub.image_tag

let user_placeholders = if ($jhub.user_placeholders | describe) != nothing {
  $jhub.user_placeholders
} else { 0 }

let desired_profiles = $jhub.desired_profiles
let default_profile = $jhub.default_profile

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
  memory: {guarantee: "2G", limit: "4G"}
  cpu: {guarantee: 0.625, limit: 1}
}

let profileList = {
  "Low": {
    display_name: "Low Power"
    description: "Up to 1 CPU, 4GiB RAM"
    kubespawner_override: {
      mem_guarantee: 2G
      mem_limit: 4G
      cpu_guarantee: 0.625 
      cpu_limit: 1
      node_selector: { capi.stackhpc.com/node-group: mediums }
    }
  },
  "Standard": {
    display_name: "Standard"
    description: "Up to 2 CPU, 8GiB RAM"
    kubespawner_override: {
      mem_guarantee: 6.25G
      mem_limit: 8G
      cpu_guarantee: 1.5 
      cpu_limit: 2
      node_selector: { capi.stackhpc.com/node-group: mediums }
    }
  }
}

let commands = [
  "bash"
  "-c"
  ([
    'cp -n /*.ipynb /home/jovyan/;'
    'dir="/home/jovyan/.ssh"; [ -d $dir ] && { chmod 700 $dir && chmod -f 600 $dir/* && chmod -f 644 $dir/*.pub; } || true;'
    'cp -t /home/jovyan /Acknowledgements.ipynb;'
    '[[ -f $HOME/.bashrc ]] || cp /etc/skel/.bashrc $HOME/;'
    '[[ -f $HOME/.profile ]] || cp /etc/skel/.profile $HOME/;'
    '[[ -f $HOME/.bash_logout ]] || cp /etc/skel/.bash_logout $HOME/;'
    '[ -d "/share" ] && [ ! -L ~/share ] && ln -s /share ~/share || true;'
  ] | str join "\n")
]

####################
# Create values.yaml
####################

let hub = {
  config: {
    Authenticator: {
      admin_users: [
        ana-v-espinoza,
	      julienchastang,
	      ...$jhub_admins
      ],
      allowed_users: [
        ana-v-espinoza,
	      julienchastang,
	      ...$jhub_admins
      ],
      allow_existing_users: true
    },
    JupyterHub: {
      authenticator_class: "github"
    }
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
  serviceAccountName: "dask-user",
  extraFiles: {
    "dask-dashboard-proxy": {
      mountPath: "/etc/jupyter/jupyter_server_config.py"
      stringData: ([
        'import re'
        ''
        'def allow_dashboard_host(handler, host):'
        '    return host in {"localhost", "127.0.0.1"} or bool('
        '        re.fullmatch('
        '            r"my-dask-cluster-[0-9a-f]{8}-[0-9a-f]-scheduler\.jhub",'
        '            host,'
        '        )'
        '    )'
        ''
        'c.ServerProxy.host_allowlist = allow_dashboard_host'
      ] | str join "\n")
    }
  },
  nodeSelector: { "capi.stackhpc.com/node-group": mediums },
  startTimeout: 600,
  ...$resources,
  defaultUrl: "/lab",
  image: {
    name: $image_name,
    tag: $image_tag
  }
  lifecycleHooks: { postStart: { exec: { command: $commands}}}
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
