#!/bin/bash

# Zeiterfassung API Deployment Script
set -e

# Configuration
COMPOSE_FILE="docker-compose.prod.yml"
ENV_FILE=".env"
BACKUP_DIR="./backups"
LOG_FILE="./deploy.log"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR:${NC} $1" | tee -a "$LOG_FILE"
}

warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARNING:${NC} $1" | tee -a "$LOG_FILE"
}

# Check if .env file exists
check_env_file() {
    if [ ! -f "$ENV_FILE" ]; then
        error "Environment file $ENV_FILE not found!"
        error "Please copy .env.template to .env and configure your settings."
        exit 1
    fi
    log "Environment file found: $ENV_FILE"
}

# Validate required environment variables
validate_env() {
    log "Validating environment variables..."
    
    source "$ENV_FILE"
    
    required_vars=("DB_HOST" "DB_NAME" "DB_USER" "DB_PASSWORD" "JWT_SECRET_KEY")
    
    for var in "${required_vars[@]}"; do
        if [ -z "${!var}" ]; then
            error "Required environment variable $var is not set!"
            exit 1
        fi
    done
    
    # Check JWT secret key length
    if [ ${#JWT_SECRET_KEY} -lt 32 ]; then
        error "JWT_SECRET_KEY must be at least 32 characters long!"
        exit 1
    fi
    
    log "Environment validation passed"
}

# Create backup directory
create_backup_dir() {
    if [ ! -d "$BACKUP_DIR" ]; then
        mkdir -p "$BACKUP_DIR"
        log "Created backup directory: $BACKUP_DIR"
    fi
}

# Backup current deployment (if exists)
backup_current() {
    if docker-compose -f "$COMPOSE_FILE" ps | grep -q "Up"; then
        log "Creating backup of current deployment..."
        
        timestamp=$(date +%Y%m%d_%H%M%S)
        backup_file="$BACKUP_DIR/backup_$timestamp.tar.gz"
        
        # Stop services gracefully
        docker-compose -f "$COMPOSE_FILE" stop
        
        # Create backup of volumes
        docker run --rm -v zeiterfassung_api_logs:/data -v "$PWD/$BACKUP_DIR":/backup alpine tar czf "/backup/logs_$timestamp.tar.gz" -C /data .
        
        log "Backup created: $backup_file"
    else
        log "No running deployment found, skipping backup"
    fi
}

# Build and deploy
deploy() {
    log "Starting deployment..."
    
    # Pull latest images
    log "Pulling latest base images..."
    docker-compose -f "$COMPOSE_FILE" pull nginx
    
    # Build application
    log "Building application..."
    docker-compose -f "$COMPOSE_FILE" build --no-cache api
    
    # Start services
    log "Starting services..."
    docker-compose -f "$COMPOSE_FILE" up -d
    
    # Wait for services to be healthy
    log "Waiting for services to be healthy..."
    timeout=300
    elapsed=0
    
    while [ $elapsed -lt $timeout ]; do
        if docker-compose -f "$COMPOSE_FILE" ps | grep -q "healthy"; then
            log "Services are healthy!"
            break
        fi
        
        sleep 10
        elapsed=$((elapsed + 10))
        log "Waiting for services... ($elapsed/$timeout seconds)"
    done
    
    if [ $elapsed -ge $timeout ]; then
        error "Services failed to become healthy within $timeout seconds"
        docker-compose -f "$COMPOSE_FILE" logs
        exit 1
    fi
}

# Health check
health_check() {
    log "Performing health check..."
    
    # Check API health endpoint
    if curl -f -s http://localhost/health/ping > /dev/null; then
        log "API health check passed"
    else
        error "API health check failed"
        docker-compose -f "$COMPOSE_FILE" logs api
        exit 1
    fi
    
    # Check detailed health
    health_response=$(curl -s http://localhost/health)
    if echo "$health_response" | grep -q '"status":"healthy"'; then
        log "Detailed health check passed"
    else
        warning "Detailed health check returned: $health_response"
    fi
}

# Cleanup old images
cleanup() {
    log "Cleaning up old Docker images..."
    docker image prune -f
    docker system prune -f --volumes
    log "Cleanup completed"
}

# Show deployment status
show_status() {
    log "Deployment Status:"
    docker-compose -f "$COMPOSE_FILE" ps
    
    log "Service Logs (last 20 lines):"
    docker-compose -f "$COMPOSE_FILE" logs --tail=20
}

# Main deployment process
main() {
    log "Starting Zeiterfassung API deployment..."
    
    check_env_file
    validate_env
    create_backup_dir
    backup_current
    deploy
    health_check
    cleanup
    show_status
    
    log "Deployment completed successfully!"
    log "API is available at: http://localhost"
    log "Health check: http://localhost/health"
}

# Handle script arguments
case "${1:-deploy}" in
    "deploy")
        main
        ;;
    "stop")
        log "Stopping services..."
        docker-compose -f "$COMPOSE_FILE" down
        ;;
    "restart")
        log "Restarting services..."
        docker-compose -f "$COMPOSE_FILE" restart
        ;;
    "logs")
        docker-compose -f "$COMPOSE_FILE" logs -f
        ;;
    "status")
        show_status
        ;;
    "health")
        health_check
        ;;
    *)
        echo "Usage: $0 {deploy|stop|restart|logs|status|health}"
        echo "  deploy  - Full deployment (default)"
        echo "  stop    - Stop all services"
        echo "  restart - Restart all services"
        echo "  logs    - Show and follow logs"
        echo "  status  - Show deployment status"
        echo "  health  - Perform health check"
        exit 1
        ;;
esac