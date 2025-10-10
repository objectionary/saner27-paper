# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

FROM yegor256/latex

WORKDIR /hn

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

COPY tables tables
RUN curl -s "https://get.sdkman.io" | bash
RUN tables/install-all-javas.sh
ENV JAVA_HOME=/root/.sdkman/candidates/java/current
ENV PATH=${JAVA_HOME}/bin:${PATH}

ENV MAVEN_VERSION=3.9.9
ENV M2_HOME=/usr/local/apache-maven/apache-maven-${MAVEN_VERSION}
RUN echo "export M2_HOME=/usr/local/apache-maven/apache-maven-${MAVEN_VERSION}" >> "${HOME}/.profile" \
  && wget --quiet "https://archive.apache.org/dist/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz" \
  && mkdir -p /usr/local/apache-maven \
  && mv "apache-maven-${MAVEN_VERSION}-bin.tar.gz" /usr/local/apache-maven \
  && tar xzvf "/usr/local/apache-maven/apache-maven-${MAVEN_VERSION}-bin.tar.gz" -C /usr/local/apache-maven/ \
  && update-alternatives --install /usr/bin/mvn mvn "${M2_HOME}/bin/mvn" 1 \
  && update-alternatives --config mvn

COPY DEPENDS.txt .
RUN /usr/bin/update-depends.sh DEPENDS.txt

COPY . .

CMD make paper.pdf
