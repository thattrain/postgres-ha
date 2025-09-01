#!/bin/bash

echo "🛑 Stopping PostgreSQL High Availability Cluster..."
echo "=================================================="

# Check if Docker Compose is available
if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed or not in PATH"
    exit 1
fi

# Stop all services
echo "🔄 Stopping all services..."
docker-compose down

if [[ "$1" == "--clean" ]]; then
    echo "🧹 Removing volumes and cleaning up..."
    docker-compose down -v
    echo "🗑️  Removing unused Docker resources..."
    docker system prune -f
    echo "✅ Complete cleanup finished!"
else
    echo "✅ Cluster stopped successfully!"
    echo "💡 Data volumes preserved. Use '--clean' flag to remove all data."
fi

echo ""
echo "📊 Remaining containers:"
docker ps -a --filter "name=postgres-ha"
