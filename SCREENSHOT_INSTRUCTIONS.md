# Instructions for Taking Grafana Dashboard Screenshot

## Access the Dashboard

1. **Open your browser** and navigate to: http://localhost:3000

2. **Login to Grafana**:
   - Username: `admin`
   - Password: `admin`
   - (You may be prompted to change password - you can skip this)

3. **Access the Dashboard**:
   - Click on "Dashboards" in the left sidebar (or the hamburger menu)
   - Click on "Observability Stack Dashboard"
   - Or directly navigate to: http://localhost:3000/d/observability-demo/

## Dashboard Overview

The dashboard should display:

✅ **Top Row (4 panels)**:
- App Health Status (Green = 1 = Healthy)
- App CPU Usage (with color coding: green < 50%, yellow < 70%, red >= 70%)
- App Memory Usage (graph)
- Request Rate (requests per second)

✅ **Second Row (2 panels)**:
- CPU Usage Over Time (time series with 70% threshold line in red)
- Request Duration Percentiles (p50, p95, p99)

✅ **Third Row (2 panels)**:
- Request Rate by Endpoint (/, /health, /load)
- Node CPU Usage (system level)

✅ **Bottom Row (2 panels)**:
- Node Memory Usage
- Requests by Status Code (pie chart)

## Taking the Screenshot

### Method 1: Browser Screenshot
1. Make sure the dashboard is fully loaded (wait 10-15 seconds)
2. Zoom out if needed (Ctrl/Cmd + "-") to fit all panels
3. Take a screenshot:
   - **Windows**: Windows Key + Shift + S
   - **Mac**: Cmd + Shift + 4
   - **Linux**: PrtScn or Shift + PrtScn

### Method 2: Browser Developer Tools
1. Press F12 to open Developer Tools
2. Press Ctrl+Shift+P (Cmd+Shift+P on Mac)
3. Type "screenshot" and select "Capture full size screenshot"

## Verifying Metrics

Before taking the screenshot, verify that data is being collected:

1. Check that panels show actual data (not "No Data")
2. Time series graphs should show lines (not flat)
3. CPU and Memory gauges should show values
4. Request rate should be > 0

If no data appears:
- Wait 30 seconds for Prometheus to scrape metrics
- Refresh the page
- Check time range (top right) is set to "Last 15 minutes"

## Triggering Alerts for Screenshot

To show active alerts in the screenshot:

```bash
# Generate continuous load to trigger CPU alert
for i in {1..200}; do curl -s http://localhost:5000/load > /dev/null & done

# Wait 1-2 minutes for alert to fire
# Then check alerts in Prometheus: http://localhost:9090/alerts
```

## Sample Screenshot Checklist

Before taking the final screenshot, ensure:
- [ ] All 10 panels are visible
- [ ] Data is showing in all panels (no "No Data" messages)
- [ ] Time series graphs show actual trends
- [ ] Color coding is working (CPU panel should be colored)
- [ ] Dashboard title "Observability Stack Dashboard" is visible
- [ ] Grafana logo and navigation are visible

## File Location

Save the screenshot as:
- `observability-stack/grafana-dashboard-screenshot.png`

Or any of these formats:
- PNG (recommended)
- JPEG
- WebP

## Viewing in Codespace

Since this is running in a Codespace, you have two options:

### Option 1: Port Forwarding (Recommended)
GitHub Codespaces automatically forwards ports. Look for:
- A popup notification saying "Your application running on port 3000 is available"
- Click "Open in Browser"
- Or go to the "PORTS" tab in VS Code and click the globe icon next to port 3000

### Option 2: Manual URL
If using VS Code desktop connected to Codespace:
- The forwarded URL will be something like: `https://<codespace-name>-3000.preview.app.github.dev`
- Check the PORTS tab for the exact URL

## Troubleshooting

**Dashboard shows "No Data":**
```bash
# Check if services are running
docker-compose ps

# Generate some traffic
for i in {1..50}; do 
  curl -s http://localhost:5000/ > /dev/null
  curl -s http://localhost:5000/health > /dev/null
done

# Wait 30 seconds and refresh Grafana
```

**Can't access Grafana:**
```bash
# Check Grafana logs
docker-compose logs grafana

# Restart Grafana
docker-compose restart grafana
```

**Prometheus datasource not working:**
- Go to Configuration → Data Sources
- Click on "Prometheus"
- Click "Save & Test" - should show "Data source is working"

## Next Steps

After taking the screenshot:
1. Save it in the project root
2. Commit it to git
3. Upload it as part of your deliverables
