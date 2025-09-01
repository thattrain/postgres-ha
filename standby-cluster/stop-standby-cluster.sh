#!/bin/bash

echo "🛑 Stopping PostgreSQL Standby High Availability Cluster..."
echo "==========================================================="

# Check if Docker Compose is available
if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed or not in PATH"
    exit 1
fi

# Stop all standby services
echo "🔄 Stopping all standby services..."
docker-compose down

if [[ "$1" == "--clean" ]]; then
    echo "🧹 Removing standby volumes and cleaning up..."
    docker-compose down -v
    echo "🗑️  Removing unused Docker resources..."
    docker system prune -f
    echo "✅ Complete standby cleanup finished!"
else
    echo "✅ Standby cluster stopped successfully!"
    echo "💡 Data volumes preserved. Use '--clean' flag to remove all standby data."
fi

echo ""
echo "📊 Remaining standby containers:"
docker ps -a --filter "name=postgres-standby"
