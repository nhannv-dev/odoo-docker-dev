# Dockerfile for Odoo Development Environment
# Base: Python 3.10 (compatible with Odoo 15-19)
# Purpose: Professional development setup with full debugging capabilities

FROM python:3.10-bullseye

LABEL maintainer="Odoo Developer"
LABEL description="Professional Odoo Development Environment with debugpy support"

# Prevent Python from writing pyc files and buffering stdout/stderr
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    DEBIAN_FRONTEND=noninteractive

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    # PostgreSQL client
    postgresql-client \
    # Build dependencies
    build-essential \
    libpq-dev \
    libsasl2-dev \
    libldap2-dev \
    libssl-dev \
    libxml2-dev \
    libxslt1-dev \
    libjpeg-dev \
    libfreetype6-dev \
    liblcms2-dev \
    libwebp-dev \
    libharfbuzz-dev \
    libfribidi-dev \
    libxcb1-dev \
    # Fonts for reports
    fonts-liberation \
    fonts-noto-cjk \
    # wkhtmltopdf dependencies
    xfonts-75dpi \
    xfonts-base \
    xfonts-encodings \
    xfonts-utils \
    fontconfig \
    libjpeg62-turbo \
    libxrender1 \
    xvfb \
    # Node.js for OWL/JS development
    nodejs \
    npm \
    # Utilities
    git \
    curl \
    wget \
    vim \
    nano \
    htop \
    less \
    # For debugging
    gdb \
    strace \
    && rm -rf /var/lib/apt/lists/*

# Install wkhtmltopdf (for PDF reports)
RUN wget -q https://github.com/wkhtmltopdf/packaging/releases/download/0.12.6.1-2/wkhtmltox_0.12.6.1-2.bullseye_amd64.deb \
    && apt-get update \
    && apt-get install -y --no-install-recommends ./wkhtmltox_0.12.6.1-2.bullseye_amd64.deb \
    && rm -f wkhtmltox_0.12.6.1-2.bullseye_amd64.deb \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies for Odoo
# These are common across Odoo 15-19
RUN pip install --no-cache-dir --upgrade pip setuptools wheel

# Core Odoo dependencies
RUN pip install --no-cache-dir \
    # Database
    psycopg2-binary==2.9.9 \
    # Web framework
    Werkzeug==2.0.3 \
    # ORM & utilities
    python-dateutil==2.8.2 \
    pytz \
    babel==2.12.1 \
    decorator==5.1.1 \
    docutils==0.19 \
    freezegun==1.2.2 \
    geoip2==4.6.0 \
    gevent==22.10.2 \
    greenlet==2.0.2 \
    idna==3.4 \
    Jinja2==3.1.2 \
    libsass==0.22.0 \
    lxml==4.9.3 \
    MarkupSafe==2.1.3 \
    num2words==0.5.12 \
    ofxparse==0.21 \
    passlib==1.7.4 \
    Pillow==10.0.1 \
    polib==1.2.0 \
    psutil==5.9.5 \
    pydot==1.4.2 \
    pyparsing==3.1.1 \
    PyPDF2==2.12.1 \
    pyserial==3.5 \
    python-ldap==3.4.3 \
    python-stdnum==1.19 \
    pyusb==1.2.1 \
    qrcode==7.4.2 \
    reportlab==4.0.4 \
    requests==2.31.0 \
    urllib3==1.26.16 \
    vobject==0.9.6.1 \
    xlrd==2.0.1 \
    XlsxWriter==3.1.2 \
    xlwt==1.3.0 \
    zeep==4.2.1

# Additional dependencies for development & custom modules
RUN pip install --no-cache-dir \
    # Debugging
    debugpy==1.8.0 \
    ipython==8.12.3 \
    ipdb==0.13.13 \
    # Data processing
    pandas==2.0.3 \
    numpy==1.24.4 \
    openpyxl==3.1.2 \
    # API & integrations
    requests-oauthlib==1.3.1 \
    PyJWT==2.8.0 \
    cryptography==41.0.4 \
    # Testing
    pytest==7.4.2 \
    pytest-cov==4.1.0 \
    coverage==7.3.2 \
    # Code quality
    pylint==2.17.5 \
    flake8==6.1.0 \
    black==23.9.1 \
    # Performance
    py-spy==0.3.14 \
    memory-profiler==0.61.0 \
    # Utilities
    python-dotenv==1.0.0 \
    click==8.1.7 \
    colorama==0.4.6

# Create odoo user
RUN useradd -ms /bin/bash -u 1000 odoo

# Create directories
RUN mkdir -p /mnt/community \
    /mnt/enterprise \
    /mnt/custom \
    /var/lib/odoo \
    /etc/odoo \
    /var/log/odoo \
    && chown -R odoo:odoo /mnt /var/lib/odoo /etc/odoo /var/log/odoo

# Set working directory
WORKDIR /mnt

# Switch to odoo user
USER odoo

# Expose ports
# 8069: Odoo web interface (will be mapped differently per version)
# 5678: debugpy default port (will be mapped differently per version)
EXPOSE 8069 5678

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8069/web/health || exit 1

# Default command (will be overridden in docker-compose)
CMD ["python3", "-m", "debugpy", "--listen", "0.0.0.0:5678", "/mnt/community/odoo-bin", "-c", "/etc/odoo/odoo.conf"]
