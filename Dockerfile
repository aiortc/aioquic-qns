FROM martenseemann/quic-network-simulator-endpoint:latest

RUN apt-get update
RUN apt-get install -y git-core python3-pip python3-venv
RUN git clone https://github.com/aiortc/aioquic && cd /aioquic && git checkout 5660897f5c72a2066bcab5a982a5aa37c132a4c1
WORKDIR /aioquic
RUN python3 -m venv env
RUN env/bin/pip install . -r requirements/examples.txt

COPY run_endpoint.sh .
RUN chmod +x run_endpoint.sh

ENTRYPOINT [ "./run_endpoint.sh" ]
