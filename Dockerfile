# ARCM (ICRA 2024) - Robust and Remote Center of Cyclic Motion control for
# redundant robots with partially unknown structure, run in GNU Octave.
#
# Build:  docker build -t osrr/longjin-lab__arcm:demo .
# Run:    docker run --rm osrr/longjin-lab__arcm:demo
#         (short fresh ode45 run of ARCM/Matlab/main.m + checks/figures of the
#          bundled 20 s result; prints "[demo] RESULT: PASS|FAIL")
# Keep the PNG figures and the fresh state:
#         docker run --rm -e ARCM_OUT=/out -v "$PWD/out:/out" \
#           --user "$(id -u):$(id -g)" osrr/longjin-lab__arcm:demo
# Longer fresh simulation (Octave needs ~80 ms per RHS evaluation, so
# 0.01 s of simulated time takes about 5 minutes):
#         docker run --rm -e ARCM_T=0.02 osrr/longjin-lab__arcm:demo
# Interactive Octave: docker run --rm -it --entrypoint octave-cli osrr/longjin-lab__arcm:demo
FROM gnuoctave/octave:9.4.0

COPY ARCM /opt/ARCM/ARCM
COPY docker /opt/ARCM/docker

ENV ARCM_ROOT=/opt/ARCM \
    ARCM_T=0.01 \
    ARCM_SEED=1

USER ubuntu
WORKDIR /home/ubuntu
ENTRYPOINT []
CMD ["/opt/ARCM/docker/run_demo.sh"]
