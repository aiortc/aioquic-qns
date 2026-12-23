FROM martenseemann/quic-network-simulator-endpoint:latest

RUN apt-get update
RUN apt-get install -y git-core python3-pip python3-venv
RUN git clone https://github.com/aiortc/aioquic && cd /aioquic && git checkout 3578b3d7e4b8e23ff16bffb38f04909f1151f3ab
WORKDIR /aioquic
RUN python3 -m venv env
RUN env/bin/pip install . -r requirements/examples.txt

COPY run_endpoint.sh .
RUN chmod +x run_endpoint.sh

ENTRYPOINT [ "./run_endpoint.sh" ]
