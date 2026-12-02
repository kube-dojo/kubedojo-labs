#!/bin/bash
# expect-exit: 0
# expect-output: ^conntrack: present$
# expect-output: ^iptables: present$
# expect-output: ^nft: (present|absent)$
# expect-output: ^tcpdump: (present|absent)$
for tool in conntrack iptables nft tcpdump; do if command -v "$tool" >/dev/null; then echo "$tool: present"; else echo "$tool: absent"; fi; done

# expect-exit: 0
# expect-output: \Amode: "?iptables"?\n\Z
KP=$(kubectl -n kube-system get configmap kube-proxy -o jsonpath='{.data.config\.conf}') && grep -E '^mode:' <<<"$KP"

# expect-exit: 0
# expect-output: ^-A KUBE-SERVICES -d 10\.96\.\d+\.\d+/32 .*--comment "trace-lab/trace-svc cluster IP".*--dport 80 -j KUBE-SVC-\S+$
# expect-output: ^-A KUBE-SVC-\S+ .*--comment "trace-lab/trace-svc -> 10\.244\.\d+\.\d+:80".*--probability 0\.5
# expect-output: (?:^-A KUBE-SEP-\S+ .*-j DNAT --to-destination 10\.244\.\d+\.\d+:80$\n(?:.*\n)*?){2}
if command -v iptables-save >/dev/null; then sudo iptables-save -t nat | grep -F 'trace-lab/trace-svc'; else echo 'iptables-save is not installed on this node.'; fi

# expect-exit: 0
# expect-output: ^rules read from: iptables$
# expect-output: ^DNAT targets:  10\.244\.\d+\.\d+:80 10\.244\.\d+\.\d+:80$
# expect-output: ^MATCH: one DNAT target per ready endpoint$
kd-dnat trace-lab/trace-svc
