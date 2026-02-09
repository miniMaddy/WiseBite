# WiseBite - Deployment Checklist

## Pre-Deployment Review

### Code Quality
- [ ] All linting errors fixed (`flutter analyze`)
- [ ] No console warnings or errors
- [ ] Code formatted (`flutter format .`)
- [ ] No hardcoded secrets or API keys
- [ ] No debug print statements in production code
- [ ] All TODOs resolved

### Testing
- [ ] Unit tests passing (`flutter test`)
- [ ] Integration tests passing
- [ ] Manual testing completed on multiple devices
- [ ] All test scenarios from TESTING_GUIDE.md passed
- [ ] Performance tests passed
- [ ] Security tests passed

### Documentation
- [ ] README.md complete and accurate
- [ ] INTEGRATION_GUIDE.md complete
- [ ] TESTING_GUIDE.md complete
- [ ] API_SPECIFICATION.md complete
- [ ] design.md complete
- [ ] Inline code comments added
- [ ] API documentation updated

### Dependencies
- [ ] All dependencies up to date
- [ ] No security vulnerabilities (`flutter pub outdated`)
- [ ] No unused dependencies
- [ ] Lock file committed (`pubspec.lock`)

---

## Backend Deployment

### Environment Setup
- [ ] Python 3.11+ installed
- [ ] Virtual environment created
- [ ] Dependencies installed (`pip install -e .`)
- [ ] .env file created with all required keys:
  - [ ] GEMINI_API_KEY
  - [ ] SPOONACULAR_API_KEY
  - [ ] DEBUG=false (production)
  - [ ] LOG_LEVEL=INFO

### Database
- [ ] PostgreSQL database created (if using)
- [ ] Database migrations run
- [ ] Backup strategy implemented
- [ ] Connection pooling configured

### API Configuration
- [ ] CORS configured correctly
- [ ] Rate limiting enabled
- [ ] Request timeout configured (10-15 seconds)
- [ ] Error handling implemented
- [ ] Logging configured

### Security
- [ ] HTTPS enabled
- [ ] SSL certificate installed
- [ ] HMAC authentication verified
- [ ] Input validation implemented
- [ ] SQL injection prevention implemented
- [ ] CORS headers set correctly
- [ ] Security headers added

### Monitoring
- [ ] Error tracking setup (Sentry, etc.)
- [ ] Performance monitoring setup
- [ ] Log aggregation setup
- [ ] Uptime monitoring setup
- [ ] Alert notifications configured

### Deployment Options

#### Option 1: Azure App Service
```bash
# Create resource group
az group create --name wisebite-rg --location eastus

# Create App Service Plan
az appservice plan create \
  --name wisebite-plan \
  --resource-group wisebite-rg \
  --sku B1 --is-linux

# Create Web App
az webapp create \
  --resource-group wisebite-rg \
  --plan wisebite-plan \
  --name wisebite-api \
  --runtime "PYTHON|3.11"

# Configure environment variables
az webapp config appsettings set \
  --resource-group wisebite-rg \
  --name wisebite-api \
  --settings \
    GEMINI_API_KEY="..." \
    SPOONACULAR_API_KEY="..." \
    DEBUG=false

# Deploy
az webapp deployment source config-zip \
  --resource-group wisebite-rg \
  --name wisebite-api \
  --src deploy.zip
```

#### Option 2: Railway
```bash
# Install Railway CLI
npm i -g @railway/cli

# Login
railway login

# Initialize project
railway init

# Set environment variables
railway variables set GEMINI_API_KEY="..."
railway variables set SPOONACULAR_API_KEY="..."

# Deploy
railway up
```

#### Option 3: Render
1. Push code to GitHub
2. Create new Web Service on Render
3. Connect GitHub repository
4. Set environment variables in Render dashboard
5. Deploy

---

## Flutter App Deployment

### Build Configuration
- [ ] App name set correctly ("WiseBite")
- [ ] Package name set correctly ("com.wisebite.app")
- [ ] Version code incremented
- [ ] Version name updated (semantic versioning)
- [ ] Icon set correctly
- [ ] Splash screen configured
- [ ] App theme configured

### Android Configuration
- [ ] minSdkVersion set to 29
- [ ] targetSdkVersion set to latest
- [ ] Permissions configured correctly
- [ ] Native code compiled (Kotlin)
- [ ] ProGuard/R8 rules configured
- [ ] Signing configuration set

### Release Build
```bash
# Generate APK
flutter build apk --release

# Generate App Bundle (for Play Store)
flutter build appbundle --release

# Output locations
# APK: build/app/outputs/flutter-apk/app-release.apk
# AAB: build/app/outputs/bundle/release/app-release.aab
```

### App Signing
- [ ] Keystore created
- [ ] Keystore password secured
- [ ] Signing certificate valid
- [ ] Certificate not expired
- [ ] Certificate backed up

### Backend URL Configuration
- [ ] Backend URL updated in `api_service.dart`
- [ ] HTTPS enabled for backend
- [ ] Certificate pinning considered (optional)
- [ ] Timeout values appropriate

### Testing Before Release
- [ ] APK tested on multiple devices
- [ ] APK tested on multiple Android versions (9, 10, 11, 12, 13, 14)
- [ ] All features tested:
  - [ ] Device registration
  - [ ] Onboarding
  - [ ] Product scanning
  - [ ] Recipe suggestions
  - [ ] Meal logging
  - [ ] Nudge generation
  - [ ] App usage monitoring
- [ ] Performance acceptable
- [ ] No crashes
- [ ] No data loss

---

## Play Store Submission

### Store Listing
- [ ] App title: "WiseBite"
- [ ] Short description (80 chars max)
- [ ] Full description (4000 chars max)
- [ ] Screenshots (minimum 2, maximum 8)
- [ ] Feature graphic (1024x500)
- [ ] Icon (512x512)
- [ ] Privacy policy URL provided
- [ ] Terms of service URL provided

### Content Rating
- [ ] Content rating questionnaire completed
- [ ] Age rating determined
- [ ] Content warnings added if needed

### Pricing & Distribution
- [ ] Pricing set (free recommended)
- [ ] Countries selected
- [ ] Device categories selected
- [ ] Tablet support configured

### Release Management
- [ ] Release name: "1.0.0"
- [ ] Release notes written
- [ ] APK/AAB uploaded
- [ ] Testing instructions provided
- [ ] Beta testing enabled (optional)

### Review Process
- [ ] Submission completed
- [ ] Review status monitored
- [ ] Feedback addressed
- [ ] Resubmission if needed
- [ ] Release scheduled

---

## Post-Deployment

### Monitoring
- [ ] Backend health check passing
- [ ] Error rates monitored
- [ ] Performance metrics monitored
- [ ] User feedback monitored
- [ ] Crash reports monitored

### Support
- [ ] Support email configured
- [ ] FAQ page created
- [ ] Troubleshooting guide available
- [ ] Bug reporting process established
- [ ] Feature request process established

### Updates
- [ ] Version control tags created
- [ ] Release notes published
- [ ] Changelog updated
- [ ] Documentation updated
- [ ] Next version planned

---

## Rollback Plan

### If Issues Occur
1. [ ] Identify issue
2. [ ] Create hotfix branch
3. [ ] Fix issue
4. [ ] Test thoroughly
5. [ ] Build new APK
6. [ ] Submit to Play Store
7. [ ] Monitor for issues

### Rollback Steps
```bash
# If backend needs rollback
git checkout <previous-version>
git pull
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000

# If app needs rollback
# Publish previous version to Play Store
# Users will receive update notification
```

---

## Performance Optimization

### Backend
- [ ] Database indexes created
- [ ] Query optimization done
- [ ] Caching implemented
- [ ] Load balancing configured (if needed)
- [ ] CDN configured (if needed)

### App
- [ ] Image compression optimized
- [ ] Database queries optimized
- [ ] Memory leaks fixed
- [ ] Battery usage optimized
- [ ] Network calls minimized

---

## Security Hardening

### Backend
- [ ] HTTPS enforced
- [ ] CORS configured
- [ ] Rate limiting enabled
- [ ] Input validation implemented
- [ ] SQL injection prevention
- [ ] XSS prevention
- [ ] CSRF protection
- [ ] Security headers added

### App
- [ ] Secure storage for credentials
- [ ] HMAC authentication verified
- [ ] Certificate pinning (optional)
- [ ] Obfuscation enabled
- [ ] Debug symbols removed
- [ ] Permissions minimized

### Data
- [ ] Encryption at rest
- [ ] Encryption in transit (HTTPS)
- [ ] Data retention policy
- [ ] Data deletion policy
- [ ] GDPR compliance
- [ ] Privacy policy updated

---

## Launch Timeline

### Week 1: Preparation
- [ ] Code review completed
- [ ] Testing completed
- [ ] Documentation finalized
- [ ] Backend deployed to staging
- [ ] App tested against staging backend

### Week 2: Backend Deployment
- [ ] Production database setup
- [ ] Backend deployed to production
- [ ] Health checks passing
- [ ] Monitoring configured
- [ ] Alerts configured

### Week 3: App Release
- [ ] APK built and signed
- [ ] Play Store submission prepared
- [ ] Screenshots uploaded
- [ ] Description finalized
- [ ] Submission sent to Play Store

### Week 4: Post-Launch
- [ ] App approved and released
- [ ] User feedback monitored
- [ ] Issues addressed
- [ ] Performance monitored
- [ ] Success metrics tracked

---

## Success Metrics

### Backend
- [ ] 99.9% uptime
- [ ] <500ms average response time
- [ ] <5% error rate
- [ ] <100ms p95 latency

### App
- [ ] <50MB APK size
- [ ] <2 second startup time
- [ ] <1% crash rate
- [ ] >4.5 star rating (target)

### User Engagement
- [ ] >1000 downloads (first month)
- [ ] >500 active users (first month)
- [ ] >50% retention (7-day)
- [ ] >30% retention (30-day)

---

## Maintenance

### Daily
- [ ] Monitor error logs
- [ ] Check uptime status
- [ ] Review user feedback

### Weekly
- [ ] Performance review
- [ ] Security audit
- [ ] Database backup verification
- [ ] Update dependencies

### Monthly
- [ ] Feature review
- [ ] Performance optimization
- [ ] Security assessment
- [ ] User analytics review

---

## Contingency Plans

### If Backend Goes Down
1. [ ] Alert team immediately
2. [ ] Check server status
3. [ ] Review recent changes
4. [ ] Rollback if needed
5. [ ] Notify users if outage >30 minutes
6. [ ] Post-mortem analysis

### If App Crashes on Launch
1. [ ] Identify crash cause
2. [ ] Create hotfix
3. [ ] Build new APK
4. [ ] Submit to Play Store
5. [ ] Communicate with users
6. [ ] Monitor crash reports

### If API Rate Limiting Triggered
1. [ ] Increase rate limits
2. [ ] Optimize API calls
3. [ ] Implement client-side caching
4. [ ] Notify users of issue
5. [ ] Monitor for recurrence

---

## Sign-Off

| Role | Name | Date | Signature |
|------|------|------|-----------|
| Frontend Lead | - | - | - |
| Backend Lead | - | - | - |
| QA Lead | - | - | - |
| Product Manager | - | - | - |

---

**Deployment Date**: [To be scheduled]

**Expected Launch**: [To be scheduled]

**Last Updated**: February 9, 2026
