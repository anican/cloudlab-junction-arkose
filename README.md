# cloudlab-junction-arkose
This CloudLab profile bootstraps a node with Junction + Caladan.

## Usage
- Instantiate the profile in CloudLab
- SSH with agent forwarding:
  ssh -A user@cloudlab-node
- Logs: /local/logs/junction-bootstrap.log

```
ssh -A user@node
sudo bash /local/repository/setup/bootstrap_junction.sh
```
