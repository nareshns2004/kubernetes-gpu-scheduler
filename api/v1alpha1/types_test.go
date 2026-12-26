package v1alpha1

import (
	"encoding/json"
	"reflect"
	"testing"
)

func TestWireContract(t *testing.T) {
	for _, input := range []string{
		`{"spec":{"nodeName":"worker"}}`,
		`{"spec":{"nodeName":"worker"},"status":{"nodeUID":"uid","observedAt":"2026-01-02T00:00:00Z","gpuModels":[{"model":"A100","count":4}],"numa":[{"id":0,"gpuCount":0}],"conditions":[{"type":"Ready","status":"Unknown","observedGeneration":0,"lastTransitionTime":"2026-01-02T00:00:00Z","reason":"Starting","message":""}]}}`,
	} {
		var node GPUNodeTopology
		if err := json.Unmarshal([]byte(input), &node); err != nil {
			t.Fatal(err)
		}
		out, err := json.Marshal(node)
		if err != nil {
			t.Fatal(err)
		}
		var want, got map[string]any
		if err := json.Unmarshal([]byte(input), &want); err != nil {
			t.Fatal(err)
		}
		if err := json.Unmarshal(out, &got); err != nil {
			t.Fatal(err)
		}
		delete(got, "metadata") // ObjectMeta may emit a null creation timestamp.
		if !reflect.DeepEqual(want, got) {
			t.Fatalf("wire fields changed: %s -> %s", input, out)
		}
	}
}
