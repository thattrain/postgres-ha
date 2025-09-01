#!/bin/bash

echo "🚀 Starting PostgreSQL Standby High Availability Cluster..."
echo "=========================================================="

# Check if Docker and Docker Compose are available
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed or not in PATH"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed or not in PATH"
    exit 1
fi

# Check if primary cluster is running
echo "🔍 Checking if primary cluster is accessible..."
if ! nc -z localhost 5000 2>/dev/null; then
    echo "⚠️  Warning: Primary cluster (localhost:5000) is not accessible"
    echo "   Make sure the primary cluster is running first!"
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Clean up any existing containers and volumes if requested
if [[ "$1" == "--clean" ]]; then
    echo "🧹 Cleaning up existing standby containers and volumes..."
    docker-compose down -v
    docker system prune -f
fi

# Start the standby cluster
echo "🔄 Starting standby etcd cluster..."
docker-compose up -d etcd1-standby etcd2-standby etcd3-standby

echo "⏳ Waiting for standby etcd cluster to be ready..."
sleep 10

echo "🔄 Starting standby PostgreSQL nodes with Patroni..."
docker-compose up -d postgres1-standby postgres2-standby postgres3-standby

echo "⏳ Waiting for standby PostgreSQL cluster to initialize and sync..."
sleep 45

echo "🔄 Starting standby HAProxy..."
docker-compose up -d haproxy-standby

echo ""
echo "✅ Standby cluster startup initiated!"
echo ""
echo "📊 Standby cluster connection endpoints:"
echo "  - Standby Primary:      localhost:15000"
echo "  - Standby Replicas:     localhost:15001" 
echo "  - Standby Read-only:    localhost:15002"
echo "  - Standby HAProxy Stats: http://localhost:17000"
echo ""
echo "🔧 Direct standby node access:"
echo "  - Standby Node 1:       localhost:15432"
echo "  - Standby Node 2:       localhost:15433"
echo "  - Standby Node 3:       localhost:15434"
echo ""
echo "📈 Standby Patroni REST APIs:"
echo "  - Standby Node 1:       http://localhost:18008"
echo "  - Standby Node 2:       http://localhost:18009"
echo "  - Standby Node 3:       http://localhost:18010"
echo ""
echo "🔐 Default credentials (same as primary):"
echo "  - Superuser:            postgres / postgres123"
echo "  - Admin user:           admin / admin123"
echo "  - Replication:          replicator / repl123"
echo ""
echo "⏳ Please wait 2-3 minutes for full standby cluster initialization and sync..."
echo "💡 Use './check-standby-cluster.sh' to verify standby cluster status"
echo "💡 The standby cluster will replicate from the primary cluster automatically"
