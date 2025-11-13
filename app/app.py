from flask import Flask, Response
import prometheus_client
from prometheus_client import Counter, Histogram, Gauge
import psutil
import time
import random

app = Flask(__name__)

# Prometheus metrics
REQUEST_COUNT = Counter('app_requests_total', 'Total number of requests', ['method', 'endpoint', 'status'])
REQUEST_DURATION = Histogram('app_request_duration_seconds', 'Request duration in seconds', ['method', 'endpoint'])
CPU_USAGE = Gauge('app_cpu_usage_percent', 'CPU usage percentage')
MEMORY_USAGE = Gauge('app_memory_usage_bytes', 'Memory usage in bytes')
APP_HEALTH = Gauge('app_health_status', 'Application health status (1=healthy, 0=unhealthy)')

# Initialize app as healthy
APP_HEALTH.set(1)

@app.route('/')
def index():
    start_time = time.time()
    
    # Simulate some processing
    time.sleep(random.uniform(0.01, 0.1))
    
    # Update metrics
    REQUEST_COUNT.labels(method='GET', endpoint='/', status='200').inc()
    REQUEST_DURATION.labels(method='GET', endpoint='/').observe(time.time() - start_time)
    
    return "Hello! This is a demo app for observability stack."

@app.route('/health')
def health():
    start_time = time.time()
    
    # Randomly toggle health status for demo purposes
    if random.random() < 0.1:  # 10% chance of being unhealthy
        APP_HEALTH.set(0)
        status = 'unhealthy'
        status_code = 503
    else:
        APP_HEALTH.set(1)
        status = 'healthy'
        status_code = 200
    
    REQUEST_COUNT.labels(method='GET', endpoint='/health', status=str(status_code)).inc()
    REQUEST_DURATION.labels(method='GET', endpoint='/health').observe(time.time() - start_time)
    
    return {"status": status}, status_code

@app.route('/load')
def load():
    """Endpoint to simulate high CPU load"""
    start_time = time.time()
    
    # Simulate CPU load
    result = sum(i * i for i in range(100000))
    
    REQUEST_COUNT.labels(method='GET', endpoint='/load', status='200').inc()
    REQUEST_DURATION.labels(method='GET', endpoint='/load').observe(time.time() - start_time)
    
    return {"message": "Load simulation complete", "result": result}

@app.route('/metrics')
def metrics():
    """Prometheus metrics endpoint"""
    # Update system metrics before returning
    try:
        CPU_USAGE.set(psutil.cpu_percent(interval=0.1))
        process = psutil.Process()
        MEMORY_USAGE.set(process.memory_info().rss)
    except Exception as e:
        print(f"Error collecting metrics: {e}")
    
    return Response(prometheus_client.generate_latest(), mimetype='text/plain')

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
