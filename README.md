# PostgreSQL High Availability with Cross-Datacenter Replication

A production-ready PostgreSQL disaster recovery solution with two independent HA clusters across data centers: DC1 (Primary) and DC2 (Standby) with asynchronous streaming replication. Built using Patroni, etcd, and HAProxy, all containerized with Docker.

## Architecture

### DC1 - Primary Data Center
- **1 Primary PostgreSQL instance** managed by Patroni for write operations
- **2 Read Replica PostgreSQL instances** for read scaling
- **3 etcd nodes** for distributed consensus and configuration storage
- **HAProxy** for load balancing and connection routing
- **Automatic failover** with leader election within the cluster
- **Read/write splitting** for optimal performance

### DC2 - Standby Data Center  
- **1 Standby PostgreSQL instance** replicating from DC1 primary
- **2 Read Replica PostgreSQL instances** for read scaling
- **3 etcd nodes** for independent consensus (separate from DC1)
- **HAProxy** for load balancing within the standby cluster
- **Asynchronous streaming replication** from DC1 primary
- **Disaster recovery** capability with promotion to primary

### Cross-Datacenter Features
- **Asynchronous streaming replication** from DC1 to DC2
- **Automatic synchronization** of all databases and changes
- **Standby promotion** capability for disaster recovery
- **Independent failover** within each datacenter
- **Geographic separation** for true disaster recovery

## Quick Start

### Prerequisites

- Docker and Docker Compose installed
- At least 8GB RAM available for both datacenters
- Ports 5000-5002, 7000, 8008-8010 (DC1) and 15000-15002, 17000, 18008-18010 (DC2) available

### 1. Start Both Datacenters

```bash
# Make management script executable
chmod +x manage-clusters.sh

# Start both datacenters (recommended)
./manage-clusters.sh start-both

# Or start datacenters individually
./manage-clusters.sh start-primary
./manage-clusters.sh start-standby
```

### 2. Verify Datacenters Status

```bash
# Check both datacenters
./manage-clusters.sh status

# Or check individually
cd primary-cluster && ./check-cluster.sh
cd standby-cluster && ./check-standby-cluster.sh
```

### 3. Connect to PostgreSQL

#### DC1 - Primary Datacenter
```bash
# Primary instance (writes)
psql -h localhost -p 5000 -U postgres

# Read replicas (reads)
psql -h localhost -p 5001 -U postgres
```

#### DC2 - Standby Datacenter (Read-only)
```bash
# Standby instance (reads)
psql -h localhost -p 15000 -U postgres

# Standby read replicas (reads)
psql -h localhost -p 15001 -U postgres
```

Default password: `postgres123`

### 4. Test Cross-Datacenter Replication

```bash
# Test replication between datacenters
./manage-clusters.sh test-replication
```

### 5. Stop Datacenters

```bash
# Stop both datacenters (preserve data)
./manage-clusters.sh stop-both

# Stop both datacenters and remove all data
./manage-clusters.sh stop-both --clean
```

## Connection Endpoints

### DC1 - Primary Datacenter
| Endpoint | Port | Purpose | Description |
|----------|------|---------|-------------|
| Primary Instance | 5000 | Writes | Routes to primary PostgreSQL instance |
| Read Replicas | 5001 | Reads | Load balances across read replica instances |
| All Instances | 5002 | Reads | Load balances across all instances |
| HAProxy Stats | 7000 | Monitoring | Web interface for HAProxy statistics |

### DC2 - Standby Datacenter
| Endpoint | Port | Purpose | Description |
|----------|------|---------|-------------|
| Standby Instance | 15000 | Reads* | Routes to standby PostgreSQL instance (read-only) |
| Standby Read Replicas | 15001 | Reads | Load balances across standby read replica instances |
| All Standby Instances | 15002 | Reads | Load balances across all standby instances |
| Standby HAProxy Stats | 17000 | Monitoring | Web interface for standby HAProxy statistics |

*Can be promoted to accept writes during disaster recovery

## Direct Instance Access

### DC1 - Primary Datacenter
| Instance | PostgreSQL | Patroni API | Role |
|----------|------------|-------------|------|
| Primary | localhost:5432 | http://localhost:8008 | Primary (Writes) |
| Replica 1 | localhost:5433 | http://localhost:8009 | Read Replica |
| Replica 2 | localhost:5434 | http://localhost:8010 | Read Replica |

### DC2 - Standby Datacenter
| Instance | PostgreSQL | Patroni API | Role |
|----------|------------|-------------|------|
| Standby | localhost:15432 | http://localhost:18008 | Standby (Read-only) |
| Replica 1 | localhost:15433 | http://localhost:18009 | Read Replica |
| Replica 2 | localhost:15434 | http://localhost:18010 | Read Replica |

## User Accounts

| Username | Password | Privileges |
|----------|----------|------------|
| postgres | postgres123 | Superuser |
| admin | admin123 | Create roles/databases |
| replicator | repl123 | Replication only |

## Monitoring and Management

### Datacenter Management Commands
```bash
# Check status of both datacenters
./manage-clusters.sh status

# Test cross-datacenter replication
./manage-clusters.sh test-replication

# Promote standby datacenter to primary (disaster recovery)
./manage-clusters.sh promote-standby

# Simulate failover test
./manage-clusters.sh failover-test
```

### HAProxy Statistics
- **DC1 - Primary datacenter**: http://localhost:7000
- **DC2 - Standby datacenter**: http://localhost:17000

Monitor:
- Connection statistics
- Server health status
- Load balancing metrics

### Patroni REST API

#### DC1 - Primary Datacenter
```bash
# Check primary datacenter status
curl http://localhost:8008/cluster

# Check primary instance health
curl http://localhost:8008/health
```

#### DC2 - Standby Datacenter
```bash
# Check standby datacenter status
curl http://localhost:18008/cluster

# Check standby instance health
curl http://localhost:18008/health
```

### Manual Failover (Within Datacenter)
```bash
# Primary datacenter failover
curl -s -XPOST http://localhost:8008/failover -d '{"leader":"postgres2"}'

# Standby datacenter failover
curl -s -XPOST http://localhost:18008/failover -d '{"leader":"postgres2-standby"}'
```

### Cross-Datacenter Operations
```bash
# Promote standby datacenter to primary
curl -s -XPATCH http://localhost:18008/config -d '{"standby_cluster": null}' -H "Content-Type: application/json"
```

## Testing High Availability

### 1. Test Cross-Datacenter Replication
```bash
# Automated replication test
./manage-clusters.sh test-replication
```

### 2. Test Primary Datacenter Failover
```bash
# Stop the current primary instance
docker stop postgres-ha-node1

# Check datacenter status - should elect new primary
cd primary-cluster && ./check-cluster.sh

# Restart the stopped instance
docker start postgres-ha-node1
```

### 3. Test Standby Datacenter Failover
```bash
# Stop the current standby instance
docker stop postgres-standby-node1

# Check standby datacenter status - should elect new standby primary
cd standby-cluster && ./check-standby-cluster.sh

# Restart the stopped instance
docker start postgres-standby-node1
```

### 4. Test Disaster Recovery (Standby Promotion)
```bash
# Simulate complete primary datacenter failure
./manage-clusters.sh failover-test
```

### 5. Test Load Balancing
```bash
# Test primary datacenter load balancing
for i in {1..5}; do
  psql -h localhost -p 5001 -U postgres -c "SELECT inet_server_addr(), inet_server_port();"
done

# Test standby datacenter load balancing  
for i in {1..5}; do
  psql -h localhost -p 15001 -U postgres -c "SELECT inet_server_addr(), inet_server_port();"
done
```

## Configuration

### Directory Structure
```
postgres-stanby-cluster/
├── manage-clusters.sh          # Main management script
├── README.md                   # This documentation
├── primary-cluster/            # DC1 - Primary datacenter configuration
│   ├── docker-compose.yml      # Primary datacenter services
│   ├── patroni-config.yml      # Primary Patroni configuration
│   ├── haproxy.cfg             # Primary HAProxy configuration
│   ├── start-cluster.sh        # Start primary datacenter
│   ├── check-cluster.sh        # Check primary datacenter status
│   └── stop-cluster.sh         # Stop primary datacenter
└── standby-cluster/            # DC2 - Standby datacenter configuration
    ├── docker-compose.yml      # Standby datacenter services
    ├── patroni-standby-config.yml  # Standby Patroni configuration
    ├── haproxy-standby.cfg     # Standby HAProxy configuration
    ├── start-standby-cluster.sh    # Start standby datacenter
    ├── check-standby-cluster.sh    # Check standby datacenter status
    └── stop-standby-cluster.sh     # Stop standby datacenter
```

### Configuration Files

#### DC1 - Primary Datacenter
- **patroni-config.yml**: Standard Patroni configuration for HA cluster
- **haproxy.cfg**: Load balancing and health checks for primary datacenter
- **docker-compose.yml**: Services definition for primary datacenter

#### DC2 - Standby Datacenter  
- **patroni-standby-config.yml**: Patroni configuration with cross-datacenter replication
- **haproxy-standby.cfg**: Load balancing for standby datacenter
- **docker-compose.yml**: Services definition for standby datacenter with different ports

## Troubleshooting

### Common Issues

**Datacenters won't start:**
- Check if all required ports are available (DC1: 5000-5002, 7000, 8008-8010; DC2: 15000-15002, 17000, 18008-18010)
- Ensure Docker has enough resources allocated (8GB+ RAM recommended)
- Review logs: `docker-compose logs`

**Cross-datacenter replication not working:**
- Ensure primary datacenter is fully started before starting standby
- Check network connectivity between datacenters
- Verify replication user credentials
- Use `./manage-clusters.sh test-replication` to diagnose

**Connection refused:**
- Wait 2-3 minutes for full initialization (standby takes longer)
- Check datacenter status with `./manage-clusters.sh status`
- Verify containers are running: `docker-compose ps`

**Split-brain scenarios:**
- Each datacenter has independent etcd preventing split-brain within datacenter
- Cross-datacenter replication uses streaming replication, not consensus

### Viewing Logs
```bash
# Primary datacenter logs
cd primary-cluster
docker-compose logs -f

# Standby datacenter logs  
cd standby-cluster
docker-compose logs -f

# Specific services
docker-compose logs -f postgres1
docker-compose logs -f postgres1-standby
```

### Reset Everything
```bash
# Reset both datacenters
./manage-clusters.sh stop-both --clean
./manage-clusters.sh start-both

# Reset individual datacenters
cd primary-cluster && ./stop-cluster.sh --clean && ./start-cluster.sh --clean
cd standby-cluster && ./stop-standby-cluster.sh --clean && ./start-standby-cluster.sh --clean
```

## Performance Tuning

Both datacenters are configured with production-ready PostgreSQL settings:
- Shared buffers: 256MB
- Effective cache size: 1GB
- WAL compression enabled
- Connection pooling via HAProxy
- Optimized for streaming replication

For production use, adjust these parameters based on your hardware:
- Modify PostgreSQL parameters in `primary-cluster/patroni-config.yml` and `standby-cluster/patroni-standby-config.yml`
- Update HAProxy maxconn values in respective `haproxy.cfg` files
- Scale container resources in respective `docker-compose.yml` files
- Consider adjusting cross-datacenter replication settings for your network latency

## Security Notes

This setup is designed for local development. For production:
- Change all default passwords in both datacenters
- Configure SSL/TLS certificates for all connections
- Restrict network access between datacenters
- Enable authentication for HAProxy stats interfaces
- Use secrets management for sensitive data
- Secure cross-datacenter replication with certificates
- Implement proper firewall rules

## Disaster Recovery Scenarios

### Scenario 1: Primary Datacenter Instance Failure
- **Impact**: Automatic failover within primary datacenter
- **Recovery**: Automatic - Patroni elects new primary instance
- **Standby**: Continues replicating from new primary instance

### Scenario 2: Complete Primary Datacenter Failure  
- **Impact**: All primary datacenter instances unavailable
- **Recovery**: Promote standby datacenter using `./manage-clusters.sh promote-standby`
- **Result**: Standby becomes new primary, accepts writes

### Scenario 3: Standby Datacenter Instance Failure
- **Impact**: Reduced standby datacenter availability
- **Recovery**: Automatic - Patroni elects new standby primary instance
- **Primary**: Unaffected, continues normal operation

### Scenario 4: Network Partition
- **Impact**: Cross-datacenter replication interrupted
- **Recovery**: Automatic reconnection when network restored
- **Result**: Standby catches up automatically

## Architecture Diagram

![System Architechture](./multi-dc-asynchronous-replication.webp)

═══► Asynchronous Streaming Replication
*Can be promoted to accept writes during disaster recovery


# Disclaimer
This just a labs therefore should not be used in production envinronment. Database should never be run in containerized environment!
