ARG ALPINE_BASE=3.22.1
ARG ROMPR_VERSION=2.29

FROM alpine:$ALPINE_BASE

ARG ROMPR_VERSION
ARG BUILD_DATE
ARG VERSION
ARG VCS_REF

LABEL org.label-schema.build-date=$BUILD_DATE \
    org.label-schema.name="docker-rompr" \
    org.label-schema.version=$VERSION \
    org.label-schema.vcs-ref=$VCS_REF \
    org.label-schema.vcs-url="https://github.com/rugarci/docker-rompr" \
    org.label-schema.vcs-type="Git" \
    org.label-schema.schema-version="1.0"

# RompR 2.x needs the PHP CLI (it starts rompr_backend.php with "nohup php") and a procps "ps aux"
# (it reads the PID from the 2nd column; busybox ps has another layout)
RUN apk add apache2 apache2-utils imagemagick php82-apache2 php82-sqlite3 php82-json php82-pdo php82-pdo_sqlite \
    php82-curl php82-gd php82-mbstring php82-xml php82-simplexml php82-session php82-mysqli php82-pdo_mysql php82-dom \
    php82-fileinfo gcompat \
    php82 procps-ng && \
    ln -sf /usr/bin/php82 /usr/bin/php

COPY rompr.conf /etc/apache2/conf.d
COPY run.sh /run.sh

ARG ZIP_FILE=rompr-$ROMPR_VERSION.zip
ARG FETCH_URL=https://github.com/fatg3erman/RompR/releases/download/$ROMPR_VERSION/$ZIP_FILE
ADD $FETCH_URL /
RUN unzip $ZIP_FILE && \
    mkdir -p /rompr/prefs /rompr/albumart && \
    chown -R root:root /rompr && \
    chown apache:apache /rompr/prefs /rompr/albumart

# musl has no GLOB_BRACE (see glob_brace.php): rewrite the calls and fail the build if one is left
COPY glob_brace.php /usr/local/lib/rompr/glob_brace.php
RUN echo "auto_prepend_file=/usr/local/lib/rompr/glob_brace.php" > /etc/php82/conf.d/99-glob-brace.ini && \
    grep -rl GLOB_BRACE /rompr | xargs -r sed -i -E 's/glob\((.*), *GLOB_BRACE\)/rompr_glob_brace(\1)/' && \
    ! grep -rn GLOB_BRACE /rompr

EXPOSE 80
ENTRYPOINT ["/run.sh"]
