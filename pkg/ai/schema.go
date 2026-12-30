package ai

// answerSchema is the JSON schema of the answer, for the servers that can force
// a model to follow one. parse still checks every answer.
var answerSchema = object(map[string]any{
	"category":   map[string]any{schemaType: schemaString, "enum": Categories},
	"root_cause": text(),
	"confidence": map[string]any{schemaType: "number"},
	"evidence":   list(text()),
	"steps":      list(text()),
	"changes": list(object(map[string]any{
		"key": text(),
		"to":  text(),
	}, "key", "to")),
}, "category", "root_cause", "confidence", "evidence", "steps", "changes")

const (
	schemaType   = "type"
	schemaString = "string"
)

func text() map[string]any { return map[string]any{schemaType: schemaString} }

func object(properties map[string]any, required ...string) map[string]any {
	return map[string]any{
		schemaType: "object", "properties": properties, "required": required, "additionalProperties": false,
	}
}

// list is bounded: a small model can repeat itself until it has no tokens left.
func list(items map[string]any) map[string]any {
	return map[string]any{schemaType: "array", "items": items, "maxItems": maxItems}
}
