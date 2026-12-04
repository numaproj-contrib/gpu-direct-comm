// Package v1alpha1 provides a ValidatingWebhook for numaflow Pipeline.
//
// When a Pipeline carries the annotation
// "gpu-direct-comm.numaproj.io/numa-network-edges", this webhook
// validates that each binding references an existing spec.edge and
// a NumaNetwork in the same namespace. Pipelines without the
// annotation pass through unchanged (non-breaking).
//
// PipelineMutator is a MutatingWebhook for Pipeline CREATE and UPDATE. For
// each direct binding in the annotation, it finds the ResourceClaimTemplate
// that NumaNetworkReconciler created for the NumaNetwork (by the
// LabelNumaNetworkName label, retrying for up to 10 seconds, because the
// template may not exist yet when both are applied together), and adds it to
// spec.vertices[*].resourceClaims of the From and To vertices (ADR-0009).
// Numaflow then creates each Vertex Pod with that claim, and DRANET attaches
// a VF to the Pod.
//
// VertexDomainMutator is a MutatingWebhook for Pod CREATE that injects
// a vertexDomain marker label and FQDN annotation into Vertex Pods
// participating in a numaNetwork direct binding. The label serves as a
// predicate filter; the FQDN (stored in an annotation per ADR-003)
// follows the format <vertex>.<pipeline>.<namespace>.vertexdomain.local
// and is consumed by VertexDomainReconciler for DNS record registration.
// For From-side Pods, the mutator also injects a VERTEX_DOMAIN_TARGETS
// env var containing comma-separated destination FQDNs (ADR-004).
//
// All webhooks run inside the controller-manager process and are
// registered on the manager's webhook server (port 9443).
package v1alpha1
