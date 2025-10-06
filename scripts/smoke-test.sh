#!/bin/bash

# ========================================
# Smoke Test Script
# ========================================
# Quick validation that infrastructure is working
# Usage: ./scripts/smoke-test.sh

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

TESTS_PASSED=0
TESTS_FAILED=0

test_result() {
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ PASS${NC} $1"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}✗ FAIL${NC} $1"
        ((TESTS_FAILED++))
    fi
}

echo "========================================="
echo "Running Smoke Tests"
echo "========================================="
echo ""

# Test 1: Kubernetes cluster connectivity
echo "Test 1: Kubernetes cluster connectivity"
kubectl cluster-info &> /dev/null
test_result "Kubernetes cluster is accessible"

# Test 2: All nodes are ready
echo "Test 2: Node status"
kubectl get nodes | grep -q "Ready"
test_result "All nodes are in Ready state"

# Test 3: System pods are running
echo "Test 3: System pods status"
PENDING_PODS=$(kubectl get pods -n kube-system --field-selector=status.phase!=Running --no-headers 2>/dev/null | wc -l)
[ "$PENDING_PODS" -eq 0 ]
test_result "All kube-system pods are running"

# Test 4: Application deployment exists
echo "Test 4: Application deployment"
kubectl get deployment sample-app -n default &> /dev/null
test_result "Sample application deployment exists"

# Test 5: Application pods are running
echo "Test 5: Application pods"
RUNNING_PODS=$(kubectl get pods -n default -l app=sample-app --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
[ "$RUNNING_PODS" -gt 0 ]
test_result "Application pods are running ($RUNNING_PODS pods)"

# Test 6: Service exists
echo "Test 6: Service"
kubectl get svc sample-app -n default &> /dev/null
test_result "Application service exists"

# Test 7: HPA exists
echo "Test 7: HorizontalPodAutoscaler"
kubectl get hpa sample-app -n default &> /dev/null
test_result "HPA is configured"

# Test 8: Network policy exists
echo "Test 8: NetworkPolicy"
kubectl get networkpolicy -n default &> /dev/null
test_result "Network policies are configured"

# Test 9: Monitoring stack
echo "Test 9: Monitoring stack"
kubectl get namespace monitoring &> /dev/null
test_result "Monitoring namespace exists"

# Test 10: Prometheus is running
echo "Test 10: Prometheus"
kubectl get pods -n monitoring -l app.kubernetes.io/name=prometheus --field-selector=status.phase=Running &> /dev/null
test_result "Prometheus is running"

echo ""
echo "========================================="
echo "Smoke Test Results"
echo "========================================="
echo -e "${GREEN}Passed: $TESTS_PASSED${NC}"
echo -e "${RED}Failed: $TESTS_FAILED${NC}"
echo "========================================="

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed!${NC}"
    exit 1
fi
