import geni.portal as portal
import geni.rspec.pg as pg

pc = portal.Context()
rspec = pg.Request()

# ---- Parameters (match what you showed; keep them adjustable) ----
pc.defineParameter("nodeCount", "Number of nodes", portal.ParameterType.INTEGER, 2)
pc.defineParameter("osImage", "OS Image URN", portal.ParameterType.STRING,
                   "urn:publicid:IDN+emulab.net+image+emulab-ops//UBUNTU24-64-STD")
pc.defineParameter("phystype", "Physical node type", portal.ParameterType.STRING, "c6620")
pc.defineParameter("startVNC", "Start VNC", portal.ParameterType.BOOLEAN, True)
pc.defineParameter("linkSpeed", "Link speed (kbps)", portal.ParameterType.INTEGER, 100000000)

pc.defineParameter("tempFileSystemMount", "Temp FS mount point", portal.ParameterType.STRING, "/mydata")
pc.defineParameter("tempFileSystemSize", "Temp FS size (GB, 0 = default/allocation)", portal.ParameterType.INTEGER, 0)

params = pc.bindParameters()

# ---- Nodes ----
nodes = []
for i in range(params.nodeCount):
    n = rspec.RawPC(f"node{i}")
    n.hardware_type = params.phystype
    n.disk_image = params.osImage

    # Temp filesystem mount (CloudLab "tempFileSystemMount")
    # If size is 0, CloudLab/geni-lib treats it as default allocation.
    n.addTempFS(params.tempFileSystemMount, params.tempFileSystemSize)

    # VNC (matches startVNC=True)
    if params.startVNC:
        try:
            n.startVNC()
        except Exception:
            # If startVNC helper isn't available in this environment, ignore.
            pass

    # Run your bootstrap script from the profile repo checkout
    n.addService(pg.Execute(shell="bash",
                            command="sudo bash /local/repository/setup/bootstrap_junction.sh"))

    nodes.append(n)

# ---- Network link between the two nodes ----
# Your "Actual" nodeCount is 2 and linkSpeed is 100000000 (100Gbps in kbps).
# Only create the link if there are at least 2 nodes.
if len(nodes) >= 2:
    link = rspec.Link("link0")
    link.bandwidth = params.linkSpeed  # kbps
    link.addInterface(nodes[0].addInterface("if0"))
    link.addInterface(nodes[1].addInterface("if1"))

pc.printRequestRSpec(rspec)
