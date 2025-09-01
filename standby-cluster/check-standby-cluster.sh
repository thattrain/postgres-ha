#!/bin/bash

echo "🔍 PostgreSQL Standby HA Cluster Status Check"
echo "=============================================="

# Check if containers are running
echo ""
echo "📦 Standby Container Status:"
docker-compose ps

echo ""
echo "🏥 Standby Patroni Cluster Status:"
echo "=================================="

# Check each standby node's Patroni status
for i in {1..3}; do
    port=$((18007 + i))
    echo ""
    echo "Standby Node $i (port $port):"
    curl -s http://localhost:$port/cluster 2>/dev/null | python3 -m json.tool 2>/dev/null || echo "❌ Standby Node $i not responding"
done

echo ""
echo "🎯 Standby HAProxy Stats:"
echo "========================="
echo "Standby HAProxy statistics available at: http://localhost:17000"

echo ""
echo "🧪 Standby Connection Tests:"
echo "============================"

# Test standby primary connection
echo -n "Standby primary endpoint (port 15000): "
if pg_isready -h localhost -p 15000 -U postgres >/dev/null 2>&1; then
    echo "✅ Ready"
else
    echo "❌ Not ready"
fi

# Test standby replica connections
echo -n "Standby replica endpoint (port 15001): "
if pg_isready -h localhost -p 15001 -U postgres >/dev/null 2>&1; then
    echo "✅ Ready"
else
    echo "❌ Not ready"
fi

# Test standby read-only connections
echo -n "Standby read-only endpoint (port 15002): "
if pg_isready -h localhost -p 15002 -U postgres >/dev/null 2>&1; then
    echo "✅ Ready"
else
    echo "❌ Not ready"
fi

echo ""
echo "🔗 Standby Connection Examples:"
echo "==============================="
echo "psql -h localhost -p 15000 -U postgres  # Standby primary (normally read-only)"
echo "psql -h localhost -p 15001 -U postgres  # Standby replicas (reads)"
echo "psql -h localhost -p 15002 -U postgres  # Standby read-only (all nodes)"
echo ""
echo "💡 Password: postgres123"

echo ""
echo "📊 Cross-cluster Replication Status:"
echo "===================================="

# Check replication lag
echo "Checking replication lag from primary cluster..."
if command -v psql &> /dev/null; then
    echo ""
    echo "Primary cluster LSN:"
    psql -h localhost -p 5000 -U postgres -t -c "SELECT pg_current_wal_lsn();" 2>/dev/null || echo "❌ Cannot connect to primary cluster"
    
    echo ""
    echo "Standby cluster received LSN:"
    psql -h localhost -p 15000 -U postgres -t -c "SELECT pg_last_wal_receive_lsn();" 2>/dev/null || echo "❌ Cannot connect to standby cluster"
    
    echo ""
    echo "Standby cluster applied LSN:"
    psql -h localhost -p 15000 -U postgres -t -c "SELECT pg_last_wal_replay_lsn();" 2>/dev/null || echo "❌ Cannot connect to standby cluster"
    
    echo ""
    echo "Replication lag in bytes:"
    psql -h localhost -p 15000 -U postgres -t -c "SELECT pg_wal_lsn_diff(pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn()) AS replay_lag;" 2>/dev/null || echo "❌ Cannot calculate lag"
else
    echo "❌ psql not available - install PostgreSQL client tools for detailed replication status"
fi

echo ""
echo "📊 Detailed Standby Cluster Info:"
echo "================================="
curl -s http://localhost:18008/patroni 2>/dev/null | python3 -m json.tool 2>/dev/null || echo "❌ Unable to fetch detailed standby cluster info"
