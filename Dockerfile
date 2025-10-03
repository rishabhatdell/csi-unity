# Copyright © 2020-2025 Dell Inc. or its subsidiaries. All Rights Reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#      http://www.apache.org/licenses/LICENSE-2.0
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

ARG GOIMAGE
ARG BASEIMAGE
ARG GOPROXY

FROM $GOIMAGE as builder
RUN mkdir -p /go/src
COPY ./ /go/src/csi-unity

WORKDIR /go/src/csi-unity
RUN mkdir -p bin && \
    go generate && \
    GOOS=linux CGO_ENABLED=0 GOARCH=amd64 go build -mod=vendor -ldflags '-extldflags "-static"' -o bin/csi-unity && \
    go run core/semver/semver.go -f mk

FROM $BASEIMAGE as driver
COPY --from=builder /go/src/csi-unity/bin/csi-unity /
COPY scripts/run.sh /
RUN chmod 777 /run.sh
ENTRYPOINT ["/run.sh"]

FROM driver as final
LABEL vendor="Dell Technologies" \
      maintainer="Dell Technologies" \
      name="csi-unity" \
      summary="CSI Driver for Dell Unity XT" \
      description="CSI Driver for provisioning persistent storage from Dell Unity XT" \
      release="1.15.0" \
      version="2.15.0" \
      license="Apache-2.0"
COPY licenses /licenses
