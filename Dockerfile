FROM ubuntu:24.04

MAINTAINER "Daniel Jacob" daniel.jacob@inrae.fr

ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# Configure timezone
ENV  DEBIAN_FRONTEND=noninteractive \
     TZ=Europe/Paris
RUN  ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

# Install essential libraries & tools
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates software-properties-common dirmngr gnupg lsb-release \
    curl wget git unzip zip vim ed build-essential pkg-config locales \
    tzdata openssl libssl-dev libcurl4-openssl-dev libxml2-dev \
    libfontconfig1-dev libfreetype6-dev libpng-dev libjpeg-dev \
	gcc-multilib apt-utils perl expat libexpat-dev \
    apache2 apache2-utils imagemagick librsvg2-bin librsvg2-common \
	libjpeg-turbo8 libpng16-16t64 libtiff6 libwebp7 fonts-dejavu-core \
 && locale-gen en_US.UTF-8 \
  # Install Perl modules
 && apt-get install -y cpanminus liburi-perl libwww-perl \
 && cpanm MIME::Base64 Digest::MD5 XML::LibXML XML::Parser::Lite \ 
          XML::NamespaceSupport XML::SAX XML::SAX::Base Class::Inspector \
 && rm -rf /var/lib/apt/lists/*

# PHP 8.4 + MODULE APACHE
RUN add-apt-repository -y ppa:ondrej/php \ 
 && apt-get install -y --no-install-recommends \
    php8.4 php8.4-cli libapache2-mod-php8.4 php8.4-common php8.4-curl \
    php8.4-mbstring php8.4-xml libphp-phpmailer \
	# php8.4-zip php8.4-gd php8.4-imagick php8.4-intl php8.4-bcmath php8.4-sqlite3 php8.4-dev 
 && a2enmod php8.4 rewrite headers expires \
 && rm -rf /var/lib/apt/lists/*

## https://cloud.r-project.org/bin/linux/ubuntu/#root
## https://cran.r-project.org/bin/linux/ubuntu/fullREADME.html

# fetch r2u GPG key
RUN mkdir -p /usr/share/keyrings \
 && gpg --homedir /tmp --no-default-keyring \
        --keyring /usr/share/keyrings/r2u.gpg \
        --keyserver keyserver.ubuntu.com \
        --recv-keys A1489FE2AB99A21A 67C2D66C4B1D4339 51716619E084DAB9

# r2u repository
RUN cat > /etc/apt/sources.list.d/r2u.sources <<'EOF'
Types: deb
URIs: https://r2u.stat.illinois.edu/ubuntu
Suites: noble
Components: main
Architectures: amd64 arm64
Signed-By: /usr/share/keyrings/r2u.gpg
EOF

# CRAN repository
RUN cat > /etc/apt/sources.list.d/cran.sources <<'EOF'
Types: deb
URIs: https://cloud.r-project.org/bin/linux/ubuntu
Suites: noble-cran40/
Components:
Architectures: amd64 arm64
Signed-By: /usr/share/keyrings/r2u.gpg
EOF

# Install R
RUN apt update -qq \
 && DEBIAN_FRONTEND=noninteractive \
 && apt install --yes --no-install-recommends r-base-core r-base-dev

# r2u repository priority
RUN echo "Package: *" > /etc/apt/preferences.d/99cranapt \
 && echo "Pin: release o=CRAN-Apt Project" >> /etc/apt/preferences.d/99cranapt \
 && echo "Pin: release l=CRAN-Apt Packages" >> /etc/apt/preferences.d/99cranapt \
 && echo "Pin-Priority: 700"  >> /etc/apt/preferences.d/99cranapt

# Install R packages
RUN apt-get install -y --no-install-recommends \
    r-cran-boot r-cran-mass r-cran-matrix r-cran-rcpp  r-cran-rcurl \
    r-cran-remotes r-cran-base64enc r-cran-mime r-cran-inline r-cran-docopt \
    r-cran-rcppparallel r-cran-foreach r-cran-doparallel r-cran-processx \
    r-cran-xtable r-cran-igraph r-cran-ggplot2 r-cran-plotly r-cran-plyr \
    r-cran-reshape r-cran-ade4 r-cran-htmlwidgets r-cran-hmisc r-cran-gplots \
    r-cran-amap r-cran-cairo r-cran-car r-cran-data.table r-cran-dendextend \
    r-cran-nortest r-cran-pls r-cran-svglite r-cran-mclust r-cran-kernlab r-cran-ks \
    r-cran-moments r-cran-ppcor r-cran-genenet \
    r-cran-biocmanager r-bioc-limma r-bioc-impute r-bioc-pcamethods r-bioc-mixomics

RUN cd /home \
 && R -e "install.packages(c('hyperSpec', 'JADE', 'KODAMA', 'networkD3'), repos='http://cran.rstudio.com/')" \
 && wget http://sourceforge.net/projects/kopls/files/K-OPLS%20for%20R/1.1.2/mac_linux_other/kopls_1.1.2.tar.gz/download \
 && mv download kopls_1.1.2.tar.gz \
 && R CMD INSTALL -library=/usr/local/Rlibs kopls_1.1.2.tar.gz \
 && rm -f kopls_1.1.2.tar.gz \
 && R -e "remotes::install_gitlab('tt104/NetDiff');"

ENV APACHE_RUN_USER=www-data \
    APACHE_RUN_GROUP=www-data \
    APACHE_LOG_DIR=/var/log/apache2 \
    APACHE_PID_FILE=/var/run/apache2.pid \
    APACHE_RUN_DIR=/var/run/apache2 \
    APACHE_LOCK_DIR=/var/lock/apache2 \
    APACHE_SERVERADMIN=admin@localhost \
    APACHE_SERVERNAME=localhost \
    APACHE_SERVERALIAS=docker.localhost \
    APACHE_DOCUMENTROOT=/var/www

# Apache configuration
COPY ./etc/apache2.conf /etc/apache2/apache2.conf

# launch server
COPY ./etc/launch-server.sh /usr/bin/launch-server.sh

# Copy the web app source code
ADD ./www /var/www/html

# Copy the statistical analysis catalog
ADD ./bswf /opt/data/bswf

RUN mkdir -p /var/www/html/tmp \
 && mkdir -p /opt/data/bswf \
 && mkdir -p /opt/data/sessions \
 && chmod 777 /var/www/html/tmp \
 && chmod 755 /usr/bin/launch-server.sh

EXPOSE 80

WORKDIR /var/www/html

CMD ["/usr/bin/launch-server.sh"]



