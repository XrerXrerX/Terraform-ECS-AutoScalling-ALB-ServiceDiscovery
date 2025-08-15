#!/bin/bash

# Test ECS App Autoscaling
# Script sederhana untuk test apakah ECS app benar-benar autoscaling

echo "🚀 Testing ECS App Autoscaling"
echo "=============================="

# Get ALB endpoint
echo "🔍 Getting ALB endpoint..."
ALB_DNS=$(aws elbv2 describe-load-balancers \
  --region ap-southeast-1 \
  --query 'LoadBalancers[0].DNSName' \
  --output text)

if [ "$ALB_DNS" = "None" ] || [ -z "$ALB_DNS" ]; then
    echo "❌ No ALB found. Please check your Terraform deployment."
    exit 1
fi

ALB_ENDPOINT="http://$ALB_DNS"
echo "✅ ALB Endpoint: $ALB_ENDPOINT"

# Check initial ECS service status
echo ""
echo "📊 Initial ECS Service Status:"
INITIAL_COUNT=$(aws ecs describe-services \
  --cluster ld-hijau-cluster \
  --services ld-hijau-app-service \
  --region ap-southeast-1 \
  --query 'services[0].runningCount' \
  --output text)

echo "   Initial running tasks: $INITIAL_COUNT"

# Function untuk check ECS service count
check_ecs_count() {
    aws ecs describe-services \
      --cluster ld-hijau-cluster \
      --services ld-hijau-app-service \
      --region ap-southeast-1 \
      --query 'services[0].runningCount' \
      --output text
}

# Function untuk generate load
generate_load() {
    local duration=$1
    local intensity=$2
    local test_name=$3
    
    echo ""
    echo "🔥 $test_name"
    echo "   Duration: ${duration}s"
    echo "   Intensity: $intensity concurrent requests"
    
    # Send concurrent requests
    for i in $(seq 1 $duration); do
        for j in $(seq 1 $intensity); do
            curl -s "$ALB_ENDPOINT/" > /dev/null &
        done
        sleep 1
    done
    
    # Wait for all requests to complete
    wait
    echo "✅ $test_name completed"
}

# Test 1: Light Load (seharusnya tidak trigger autoscaling)
echo ""
echo "📊 Test 1: Light Load (should NOT trigger autoscaling)"
generate_load 30 5 "Light Load Test"

# Check count after light load
sleep 10
COUNT_AFTER_LIGHT=$(check_ecs_count)
echo "   Tasks after light load: $COUNT_AFTER_LIGHT"

# Test 2: Heavy Load (seharusnya trigger autoscaling)
echo ""
echo "📊 Test 2: Heavy Load (should trigger autoscaling)"
generate_load 60 50 "Heavy Load Test"

# Check count after heavy load
sleep 10
COUNT_AFTER_HEAVY=$(check_ecs_count)
echo "   Tasks after heavy load: $COUNT_AFTER_HEAVY"

# Test 3: Sustained Load (untuk memastikan autoscaling bekerja)
echo ""
echo "📊 Test 3: Sustained Load (to confirm autoscaling)"
generate_load 120 100 "Sustained Load Test"

# Check final count
sleep 10
FINAL_COUNT=$(check_ecs_count)
echo "   Final tasks count: $FINAL_COUNT"

# Summary
echo ""
echo "📈 AUTOSCALING TEST SUMMARY"
echo "==========================="
echo "Initial tasks: $INITIAL_COUNT"
echo "After light load: $COUNT_AFTER_LIGHT"
echo "After heavy load: $COUNT_AFTER_HEAVY"
echo "Final tasks: $FINAL_COUNT"

if [ "$FINAL_COUNT" -gt "$INITIAL_COUNT" ]; then
    echo "✅ AUTOSCALING WORKING: Tasks increased from $INITIAL_COUNT to $FINAL_COUNT"
else
    echo "❌ AUTOSCALING NOT WORKING: Tasks remained at $INITIAL_COUNT"
    echo "   Check:"
    echo "   - CloudWatch alarms"
    echo "   - ECS service autoscaling policy"
    echo "   - CPU utilization metrics"
fi

echo ""
echo "🔍 Check scaling activities:"
aws application-autoscaling describe-scaling-activities \
  --service-namespace ecs \
  --resource-id "service/ld-hijau-cluster/ld-hijau-app-service" \
  --region ap-southeast-1 \
  --max-items 3 \
  --query 'ScalingActivities[].{StartTime:StartTime,Description:Description,StatusCode:StatusCode}' \
  --output table
