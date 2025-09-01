#!/bin/bash

# PostgreSQL HA Clusters Management Script
# Manages both primary and standby clusters

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
    echo "🔧 PostgreSQL HA Clusters Management"
    echo "===================================="
    echo ""
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  start-primary [--clean]     Start the primary cluster"
    echo "  start-standby [--clean]     Start the standby cluster"
    echo "  start-both [--clean]        Start both clusters (primary first)"
    echo "  stop-primary [--clean]      Stop the primary cluster"
    echo "  stop-standby [--clean]      Stop the standby cluster"
    echo "  stop-both [--clean]         Stop both clusters"
    echo "  status                      Check status of both clusters"
    echo "  promote-standby             Promote standby cluster to primary"
    echo "  test-replication           Test cross-cluster replication"
    echo "  failover-test              Simulate primary failure and recovery"
    echo ""
    echo "Options:"
    echo "  --clean                     Clean volumes and containers"
    echo ""
    echo "Examples:"
    echo "  $0 start-both               # Start both clusters"
    echo "  $0 status                   # Check status"
    echo "  $0 test-replication         # Test replication"
    echo "  $0 stop-both --clean        # Stop and clean everything"
}

start_primary() {
    echo "🚀 Starting Primary Cluster..."
    cd "$SCRIPT_DIR/primary-cluster"
    chmod +x *.sh
    ./start-cluster.sh "$1"
}

start_standby() {
    echo "🚀 Starting Standby Cluster..."
    cd "$SCRIPT_DIR/standby-cluster"
    chmod +x *.sh
    ./start-standby-cluster.sh "$1"
}

stop_primary() {
    echo "🛑 Stopping Primary Cluster..."
    cd "$SCRIPT_DIR/primary-cluster"
    ./stop-cluster.sh "$1"
}

stop_standby() {
    echo "🛑 Stopping Standby Cluster..."
    cd "$SCRIPT_DIR/standby-cluster"
    ./stop-standby-cluster.sh "$1"
}

check_status() {
    echo "📊 Checking Both Clusters Status"
    echo "================================="
    
    echo ""
    echo "🔵 PRIMARY CLUSTER STATUS:"
    echo "=========================="
    cd "$SCRIPT_DIR/primary-cluster"
    ./check-cluster.sh
    
    echo ""
    echo "🟡 STANDBY CLUSTER STATUS:"
    echo "=========================="
    cd "$SCRIPT_DIR/standby-cluster"
    ./check-standby-cluster.sh
}

promote_standby() {
    echo "⚡ Promoting Standby Cluster to Primary"
    echo "======================================="
    
    if ! command -v curl &> /dev/null; then
        echo "❌ curl is required for promotion"
        exit 1
    fi
    
    echo "🔄 Promoting standby cluster leader..."
    # Promote the standby cluster by disabling standby mode
    curl -s -XPATCH http://localhost:18008/config \
         -d '{"standby_cluster": null}' \
         -H "Content-Type: application/json"
    
    echo ""
    echo "✅ Standby cluster promotion initiated!"
    echo "💡 The standby cluster is now accepting writes on port 15000"
    echo "💡 You may need to update your application connection strings"
    echo "💡 Use 'status' command to verify the promotion"
}

test_replication() {
    echo "🧪 Testing Cross-cluster Replication"
    echo "===================================="
    
    if ! command -v psql &> /dev/null; then
        echo "❌ psql is required for replication testing"
        echo "   Install PostgreSQL client tools"
        exit 1
    fi
    
    # Create test data on primary
    echo "📝 Creating test data on primary cluster..."
    TEST_TABLE="replication_test_$(date +%s)"
    
    psql -h localhost -p 5000 -U postgres -c "
        CREATE TABLE IF NOT EXISTS $TEST_TABLE (
            id SERIAL PRIMARY KEY,
            created_at TIMESTAMP DEFAULT NOW(),
            data TEXT
        );
        INSERT INTO $TEST_TABLE (data) VALUES ('Test data from primary cluster');
    " 2>/dev/null
    
    echo "⏳ Waiting for replication (5 seconds)..."
    sleep 5
    
    # Check if data replicated to standby
    echo "🔍 Checking data on standby cluster..."
    STANDBY_COUNT=$(psql -h localhost -p 15000 -U postgres -t -c "
        SELECT COUNT(*) FROM $TEST_TABLE WHERE data = 'Test data from primary cluster';
    " 2>/dev/null | tr -d ' ')
    
    if [[ "$STANDBY_COUNT" == "1" ]]; then
        echo "✅ Replication test PASSED!"
        echo "   Data successfully replicated from primary to standby"
    else
        echo "❌ Replication test FAILED!"
        echo "   Data not found on standby cluster"
    fi
    
    # Cleanup
    echo "🧹 Cleaning up test data..."
    psql -h localhost -p 5000 -U postgres -c "DROP TABLE IF EXISTS $TEST_TABLE;" 2>/dev/null
    
    echo ""
    echo "📊 Replication lag information:"
    psql -h localhost -p 15000 -U postgres -c "
        SELECT 
            pg_last_wal_receive_lsn() AS received_lsn,
            pg_last_wal_replay_lsn() AS replayed_lsn,
            pg_wal_lsn_diff(pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn()) AS lag_bytes;
    " 2>/dev/null
}

failover_test() {
    echo "💥 Simulating Failover Test"
    echo "==========================="
    
    echo "⚠️  This test will:"
    echo "   1. Stop the primary cluster"
    echo "   2. Promote the standby cluster"
    echo "   3. Restart the original primary as a new standby"
    echo ""
    read -p "Continue with failover test? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Failover test cancelled."
        exit 0
    fi
    
    echo "🛑 Stopping primary cluster..."
    stop_primary
    
    echo "⏳ Waiting for failover detection..."
    sleep 10
    
    echo "⚡ Promoting standby cluster..."
    promote_standby
    
    echo "⏳ Waiting for promotion to complete..."
    sleep 15
    
    echo "✅ Failover test completed!"
    echo "💡 Standby cluster is now the active primary"
    echo "💡 Original primary cluster is stopped"
    echo "💡 Use 'start-primary' to bring back the original cluster as standby"
}

# Main script logic
case "$1" in
    "start-primary")
        start_primary "$2"
        ;;
    "start-standby")
        start_standby "$2"
        ;;
    "start-both")
        echo "🚀 Starting Both Clusters"
        echo "========================="
        start_primary "$2"
        echo ""
        echo "⏳ Waiting 30 seconds before starting standby..."
        sleep 30
        start_standby "$2"
        ;;
    "stop-primary")
        stop_primary "$2"
        ;;
    "stop-standby")
        stop_standby "$2"
        ;;
    "stop-both")
        echo "🛑 Stopping Both Clusters"
        echo "========================="
        stop_standby "$2"
        echo ""
        stop_primary "$2"
        ;;
    "status")
        check_status
        ;;
    "promote-standby")
        promote_standby
        ;;
    "test-replication")
        test_replication
        ;;
    "failover-test")
        failover_test
        ;;
    "help"|"-h"|"--help")
        show_help
        ;;
    *)
        echo "❌ Unknown command: $1"
        echo ""
        show_help
        exit 1
        ;;
esac
