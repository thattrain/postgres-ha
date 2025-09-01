#!/bin/bash

echo "🚀 Starting PostgreSQL High Availability Cluster..."
echo "=================================================="

# Check if Docker and Docker Compose are available
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed or not in PATH"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed or not in PATH"
    exit 1
fi

# Clean up any existing containers and volumes if requested
if [[ "$1" == "--clean" ]]; then
    echo "🧹 Cleaning up existing containers and volumes..."
    docker-compose down -v
    docker system prune -f
fi

# Start the cluster
echo "🔄 Starting etcd cluster..."
docker-compose up -d etcd1 etcd2 etcd3

echo "⏳ Waiting for etcd cluster to be ready..."
sleep 10

echo "🔄 Starting PostgreSQL nodes with Patroni..."
docker-compose up -d postgres1 postgres2 postgres3

echo "⏳ Waiting for PostgreSQL cluster to initialize..."
sleep 30

echo "🔄 Starting HAProxy..."
docker-compose up -d haproxy

echo ""
echo "✅ Cluster startup initiated!"
echo ""
echo "📊 Connection endpoints:"
echo "  - Primary (writes):     localhost:5000"
echo "  - Replicas (reads):     localhost:5001" 
echo "  - Read-only (all):      localhost:5002"
echo "  - HAProxy Stats:        http://localhost:7000"
echo ""
echo "🔧 Direct node access:"
echo "  - Node 1:              localhost:5432"
echo "  - Node 2:              localhost:5433"
echo "  - Node 3:              localhost:5434"
echo ""
echo "📈 Patroni REST APIs:"
echo "  - Node 1:              http://localhost:8008"
echo "  - Node 2:              http://localhost:8009"
echo "  - Node 3:              http://localhost:8010"
echo ""
echo "🔐 Default credentials:"
echo "  - Superuser:           postgres / postgres123"
echo "  - Admin user:          admin / admin123"
echo "  - Replication:         replicator / repl123"
echo ""
echo "⏳ Please wait 1-2 minutes for full cluster initialization..."
echo "💡 Use './check-cluster.sh' to verify cluster status"
