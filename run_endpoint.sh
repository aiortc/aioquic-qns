#!/bin/bash

# Set up the routing needed for the simulation.
/setup.sh

# The following variables are available for use:
# - ROLE contains the role of this execution context, client or server
# - SERVER_PARAMS contains user-supplied command line parameters
# - CLIENT_PARAMS contains user-supplied command line parameters

LOG_PARAMS=""
if [ -n "$QLOGDIR" ]; then
    LOG_PARAMS="$LOG_PARAMS --quic-log $QLOGDIR"
fi
if [ -n "$SSLKEYLOGFILE" ]; then
    LOG_PARAMS="$LOG_PARAMS --secrets-log $SSLKEYLOGFILE"
fi

if [ -n "$TESTCASE" ]; then
    # interop runner
    case "$TESTCASE" in
        "chacha20")
            CLIENT_PARAMS="--legacy-http --cipher-suites TLS_CHACHA20_POLY1305_SHA256"
            SERVER_PARAMS="--legacy-http"
            ;;
        "handshake")
            CLIENT_PARAMS="--legacy-http"
            SERVER_PARAMS="--legacy-http"
            ;;
        "http3")
            ;;
        "keyupdate")
            CLIENT_PARAMS="--legacy-http --key-update"
            SERVER_PARAMS="--legacy-http"
            ;;
        "multiconnect")
            CLIENT_PARAMS="--legacy-http"
            SERVER_PARAMS="--legacy-http"
            ;;
        "resumption")
            CLIENT_PARAMS="--legacy-http --session-ticket session.ticket"
            SERVER_PARAMS="--legacy-http"
            ;;
        "retry")
            CLIENT_PARAMS="--legacy-http"
            SERVER_PARAMS="--legacy-http --retry"
            ;;
        "transfer")
            CLIENT_PARAMS="--legacy-http --max-data 262144 --max-stream-data 262144"
            SERVER_PARAMS="--legacy-http"
            ;;
        "v2")
            CLIENT_PARAMS="--legacy-http --negotiate-v2"
            SERVER_PARAMS="--legacy-http"
            ;;
        "zerortt")
            # Turn off path MTU discovery, as the runner counts the probes as 1-RTT
            # data, which the test limits. This can be removed once this is merged:
            # https://github.com/quic-interop/quic-interop-runner/pull/538
            CLIENT_PARAMS="--legacy-http --session-ticket session.ticket --zero-rtt --max-datagram-size 1200"
            SERVER_PARAMS="--legacy-http"
            ;;
        *)
            exit 127
            ;;
    esac

    if [ "$ROLE" = "server" ]; then
        export STATIC_ROOT=/www
    fi
else
    # network simulator
    REQUESTS="https://server/1000000"
fi

run_client() {
    env/bin/python examples/http3_client.py \
        --insecure \
        --output-dir /downloads \
        --verbose \
        $LOG_PARAMS \
        $CLIENT_PARAMS \
        $@ 2>> /logs/stderr.log
}

if [ "$ROLE" = "client" ]; then
    # Wait for the simulator to start up.
    /wait-for-it.sh sim:57832 -s -t 30

    echo "Starting client"
    case "$TESTCASE" in
    "multiconnect")
        for req in $REQUESTS; do
            echo $req
            run_client $req
        done
        ;;
    "resumption"|"zerortt")
        arr=($REQUESTS)
        run_client ${arr[0]}
        run_client ${arr[@]:1}
        ;;
    *)
        run_client $REQUESTS
        ;;
    esac
elif [ "$ROLE" = "server" ]; then
    echo "Starting server"
    env/bin/python examples/http3_server.py \
        --certificate /certs/cert.pem \
        --port 443 \
        --private-key /certs/priv.key \
        --verbose \
        $LOG_PARAMS \
        $SERVER_PARAMS 2>> /logs/stderr.log
fi
