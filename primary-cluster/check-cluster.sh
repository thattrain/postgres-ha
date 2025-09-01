#!/bin/bash

echo "🔍 PostgreSQL HA Cluster Status Check"
echo "====================================="

# Check if containers are running
echo ""
echo "📦 Container Status:"
docker-compose ps

echo ""
echo "🏥 Patroni Cluster Status:"
echo "=========================="

# Check each node's Patroni status
for i in {1..3}; do
    port=$((8007 + i))
    echo ""
    echo "Node $i (port $port):"
    curl -s http://localhost:$port/cluster 2>/dev/null | python3 -m json.tool 2>/dev/null || echo "❌ Node $i not responding"
done

echo ""
echo "🎯 HAProxy Stats:"
echo "================"
echo "HAProxy statistics available at: http://localhost:7000"

echo ""
echo "🧪 Connection Tests:"
echo "==================="

# Test primary connection
echo -n "Primary endpoint (port 5000): "
if pg_isready -h localhost -p 5000 -U postgres >/dev/null 2>&1; then
    echo "✅ Ready"
else
    echo "❌ Not ready"
fi

# Test replica connections
echo -n "Replica endpoint (port 5001): "
if pg_isready -h localhost -p 5001 -U postgres >/dev/null 2>&1; then
    echo "✅ Ready"
else
    echo "❌ Not ready"
fi

# Test read-only connections
echo -n "Read-only endpoint (port 5002): "
if pg_isready -h localhost -p 5002 -U postgres >/dev/null 2>&1; then
    echo "✅ Ready"
else
    echo "❌ Not ready"
fi

echo ""
echo "🔗 Quick Connection Examples:"
echo "============================"
echo "psql -h localhost -p 5000 -U postgres  # Primary (writes)"
echo "psql -h localhost -p 5001 -U postgres  # Replicas (reads)"
echo "psql -h localhost -p 5002 -U postgres  # Read-only (all nodes)"
echo ""
echo "💡 Password: postgres123"

echo ""
echo "📊 Detailed Cluster Info:"
echo "========================="
curl -s http://localhost:8008/patroni 2>/dev/null | python3 -m json.tool 2>/dev/null || echo "❌ Unable to fetch detailed cluster info"
