package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"

	"github.com/gorilla/mux"
	"github.com/gorilla/websocket"
	"github.com/joho/godotenv"
	"github.com/rs/zerolog"
)

// YLDS Event Types
type MintFromReceiptEvent struct {
	ReceiptID        string `json:"receipt_id"`
	Asset            string `json:"asset"`
	Chain            string `json:"chain"`
	TxHash           string `json:"tx_hash"`
	Amount           uint64 `json:"amount"`
	Recipient        string `json:"recipient"`
	Minter           string `json:"minter"`
	TotalSupplyAfter uint64 `json:"total_supply_after"`
	Timestamp        int64  `json:"timestamp"`
	SuiTxHash        string `json:"sui_tx_hash"`
}

type BurnEvent struct {
	Amount           uint64 `json:"amount"`
	Burner           string `json:"burner"`
	TotalSupplyAfter uint64 `json:"total_supply_after"`
	Timestamp        int64  `json:"timestamp"`
	SuiTxHash        string `json:"sui_tx_hash"`
}

type ComplianceEvent struct {
	Action        string `json:"action"`
	TargetAddress string `json:"target_address"`
	Officer       string `json:"officer"`
	Reason        string `json:"reason"`
	Timestamp     int64  `json:"timestamp"`
	SuiTxHash     string `json:"sui_tx_hash"`
}

type DenyListEvent struct {
	Action        string `json:"action"`
	TargetAddress string `json:"target_address"`
	Manager       string `json:"manager"`
	Reason        string `json:"reason"`
	Timestamp     int64  `json:"timestamp"`
	SuiTxHash     string `json:"sui_tx_hash"`
}

type AdminEvent struct {
	Action    string `json:"action"`
	Admin     string `json:"admin"`
	Details   string `json:"details"`
	Timestamp int64  `json:"timestamp"`
	SuiTxHash string `json:"sui_tx_hash"`
}

// Transfer Event (from Sui system)
type TransferEvent struct {
	From      string `json:"from"`
	To        string `json:"to"`
	Amount    uint64 `json:"amount"`
	Timestamp int64  `json:"timestamp"`
	SuiTxHash string `json:"sui_tx_hash"`
}

// Combined Event for API responses
type YLDSEvent struct {
	Type      string      `json:"type"`
	Data      interface{} `json:"data"`
	Timestamp int64       `json:"timestamp"`
	SuiTxHash string      `json:"sui_tx_hash"`
}

// Sui RPC Response structures
type SuiEvent struct {
	ID          SuiEventID      `json:"id"`
	PackageID   string          `json:"packageId"`
	EventType   string          `json:"type"`
	Sender      string          `json:"sender"`
	ParsedJSON  json.RawMessage `json:"parsedJSON"`
	TimestampMS string          `json:"timestampMs"`
}

type SuiEventID struct {
	TxDigest string `json:"txDigest"`
	EventSeq string `json:"eventSeq"`
}

type SuiRPCResponse struct {
	JSONRPC string         `json:"jsonrpc"`
	Result  SuiQueryResult `json:"result"`
	ID      int            `json:"id"`
	Error   *SuiRPCError   `json:"error,omitempty"`
}

type SuiQueryResult struct {
	Data        []SuiEvent `json:"data"`
	NextCursor  *string    `json:"nextCursor"`
	HasNextPage bool       `json:"hasNextPage"`
}

type SuiRPCError struct {
	Code    int    `json:"code"`
	Message string `json:"message"`
}

// Configuration
type Config struct {
	SuiRPCURL             string
	PackageID             string
	PollInterval          time.Duration
	HTTPPort              int
	EnableWebSocket       bool
	TrackMintEvents       bool
	TrackBurnEvents       bool
	TrackTransferEvents   bool
	TrackComplianceEvents bool
	Logger                zerolog.Logger
}

// Event Store (in-memory for simplicity, can be replaced with database)
type EventStore struct {
	Events []YLDSEvent `json:"events"`
}

// Service struct
type YLDSService struct {
	config    *Config
	store     *EventStore
	clients   map[*websocket.Conn]bool
	broadcast chan YLDSEvent
	upgrader  websocket.Upgrader
}

func main() {
	// Load environment variables
	if err := godotenv.Load(); err != nil {
		log.Println("No .env file found, using environment variables")
	}

	// Initialize configuration
	config := loadConfig()

	// Initialize service
	service := &YLDSService{
		config:    config,
		store:     &EventStore{Events: make([]YLDSEvent, 0)},
		clients:   make(map[*websocket.Conn]bool),
		broadcast: make(chan YLDSEvent),
		upgrader: websocket.Upgrader{
			CheckOrigin: func(r *http.Request) bool {
				return true // Allow all origins for development
			},
		},
	}

	// Start event polling goroutine
	go service.pollEvents()

	// Start WebSocket broadcaster
	if config.EnableWebSocket {
		go service.handleBroadcast()
	}

	// Setup HTTP routes
	service.setupRoutes()

	config.Logger.Info().
		Str("port", strconv.Itoa(config.HTTPPort)).
		Str("package_id", config.PackageID).
		Str("rpc_url", config.SuiRPCURL).
		Msg("YLDS Event Parser Service Started")

	// Start HTTP server
	log.Fatal(http.ListenAndServe(fmt.Sprintf(":%d", config.HTTPPort), nil))
}

func loadConfig() *Config {
	// Setup logger
	zerolog.TimeFieldFormat = zerolog.TimeFormatUnix
	logger := zerolog.New(os.Stdout).With().Timestamp().Logger()

	logLevel := getEnv("LOG_LEVEL", "info")
	switch logLevel {
	case "debug":
		zerolog.SetGlobalLevel(zerolog.DebugLevel)
	case "warn":
		zerolog.SetGlobalLevel(zerolog.WarnLevel)
	case "error":
		zerolog.SetGlobalLevel(zerolog.ErrorLevel)
	default:
		zerolog.SetGlobalLevel(zerolog.InfoLevel)
	}

	pollInterval, _ := time.ParseDuration(getEnv("POLL_INTERVAL", "5s"))
	httpPort, _ := strconv.Atoi(getEnv("HTTP_PORT", "8080"))

	return &Config{
		SuiRPCURL:             getEnv("SUI_RPC_URL", "http://localhost:9000"),
		PackageID:             getEnv("PACKAGE_ID", ""),
		PollInterval:          pollInterval,
		HTTPPort:              httpPort,
		EnableWebSocket:       getBoolEnv("ENABLE_WEBSOCKET", true),
		TrackMintEvents:       getBoolEnv("TRACK_MINT_EVENTS", true),
		TrackBurnEvents:       getBoolEnv("TRACK_BURN_EVENTS", true),
		TrackTransferEvents:   getBoolEnv("TRACK_TRANSFER_EVENTS", true),
		TrackComplianceEvents: getBoolEnv("TRACK_COMPLIANCE_EVENTS", true),
		Logger:                logger,
	}
}

func getEnv(key, defaultValue string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return defaultValue
}

func getBoolEnv(key string, defaultValue bool) bool {
	if value := os.Getenv(key); value != "" {
		if parsed, err := strconv.ParseBool(value); err == nil {
			return parsed
		}
	}
	return defaultValue
}

func (s *YLDSService) setupRoutes() {
	r := mux.NewRouter()

	// API routes
	r.HandleFunc("/health", s.healthCheck).Methods("GET")
	r.HandleFunc("/events", s.getEvents).Methods("GET")
	r.HandleFunc("/events/mint", s.getMintEvents).Methods("GET")
	r.HandleFunc("/events/burn", s.getBurnEvents).Methods("GET")
	r.HandleFunc("/events/transfer", s.getTransferEvents).Methods("GET")
	r.HandleFunc("/events/compliance", s.getComplianceEvents).Methods("GET")
	r.HandleFunc("/stats", s.getStats).Methods("GET")

	// WebSocket endpoint
	if s.config.EnableWebSocket {
		r.HandleFunc("/ws", s.handleWebSocket)
	}

	// Serve static files for basic web interface
	r.PathPrefix("/").Handler(http.FileServer(http.Dir("./static/")))

	http.Handle("/", r)
}

func (s *YLDSService) healthCheck(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]interface{}{
		"status":         "healthy",
		"service":        "ylds-event-parser",
		"package_id":     s.config.PackageID,
		"timestamp":      time.Now().Unix(),
		"events_tracked": len(s.store.Events),
	})
}

func (s *YLDSService) getEvents(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	// Parse query parameters
	limit := 100
	if l := r.URL.Query().Get("limit"); l != "" {
		if parsed, err := strconv.Atoi(l); err == nil && parsed > 0 {
			limit = parsed
		}
	}

	// Get last N events
	events := s.store.Events
	if len(events) > limit {
		events = events[len(events)-limit:]
	}

	json.NewEncoder(w).Encode(map[string]interface{}{
		"events": events,
		"total":  len(s.store.Events),
		"limit":  limit,
	})
}

func (s *YLDSService) getMintEvents(w http.ResponseWriter, r *http.Request) {
	s.getEventsByType(w, r, "mint")
}

func (s *YLDSService) getBurnEvents(w http.ResponseWriter, r *http.Request) {
	s.getEventsByType(w, r, "burn")
}

func (s *YLDSService) getTransferEvents(w http.ResponseWriter, r *http.Request) {
	s.getEventsByType(w, r, "transfer")
}

func (s *YLDSService) getComplianceEvents(w http.ResponseWriter, r *http.Request) {
	s.getEventsByType(w, r, "compliance")
}

func (s *YLDSService) getEventsByType(w http.ResponseWriter, r *http.Request, eventType string) {
	w.Header().Set("Content-Type", "application/json")

	var filteredEvents []YLDSEvent
	for _, event := range s.store.Events {
		if event.Type == eventType {
			filteredEvents = append(filteredEvents, event)
		}
	}

	json.NewEncoder(w).Encode(map[string]interface{}{
		"events": filteredEvents,
		"type":   eventType,
		"count":  len(filteredEvents),
	})
}

func (s *YLDSService) getStats(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	stats := make(map[string]int)
	var totalMinted, totalBurned uint64

	for _, event := range s.store.Events {
		stats[event.Type]++

		switch event.Type {
		case "mint":
			if mintData, ok := event.Data.(MintFromReceiptEvent); ok {
				totalMinted += mintData.Amount
			}
		case "burn":
			if burnData, ok := event.Data.(BurnEvent); ok {
				totalBurned += burnData.Amount
			}
		}
	}

	json.NewEncoder(w).Encode(map[string]interface{}{
		"event_counts":   stats,
		"total_events":   len(s.store.Events),
		"total_minted":   totalMinted,
		"total_burned":   totalBurned,
		"current_supply": totalMinted - totalBurned,
		"package_id":     s.config.PackageID,
	})
}

func (s *YLDSService) handleWebSocket(w http.ResponseWriter, r *http.Request) {
	conn, err := s.upgrader.Upgrade(w, r, nil)
	if err != nil {
		s.config.Logger.Error().Err(err).Msg("WebSocket upgrade failed")
		return
	}
	defer conn.Close()

	s.clients[conn] = true
	s.config.Logger.Info().Msg("New WebSocket client connected")

	// Send recent events to new client
	recentEvents := s.store.Events
	if len(recentEvents) > 10 {
		recentEvents = recentEvents[len(recentEvents)-10:]
	}

	for _, event := range recentEvents {
		if err := conn.WriteJSON(event); err != nil {
			s.config.Logger.Error().Err(err).Msg("Failed to send recent events")
			break
		}
	}

	// Keep connection alive and handle disconnection
	for {
		_, _, err := conn.ReadMessage()
		if err != nil {
			s.config.Logger.Info().Msg("WebSocket client disconnected")
			delete(s.clients, conn)
			break
		}
	}
}

func (s *YLDSService) handleBroadcast() {
	for {
		event := <-s.broadcast

		// Broadcast to all connected WebSocket clients
		for client := range s.clients {
			err := client.WriteJSON(event)
			if err != nil {
				s.config.Logger.Error().Err(err).Msg("Failed to broadcast to WebSocket client")
				client.Close()
				delete(s.clients, client)
			}
		}
	}
}

func (s *YLDSService) pollEvents() {
	if s.config.PackageID == "" {
		s.config.Logger.Fatal().Msg("PACKAGE_ID is required")
		return
	}

	var cursor *string
	ticker := time.NewTicker(s.config.PollInterval)
	defer ticker.Stop()

	s.config.Logger.Info().
		Str("interval", s.config.PollInterval.String()).
		Msg("Started event polling")

	for {
		select {
		case <-ticker.C:
			events, nextCursor, err := s.queryEvents(cursor)
			if err != nil {
				s.config.Logger.Error().Err(err).Msg("Failed to query events")
				continue
			}

			for _, event := range events {
				s.processEvent(event)
			}

			cursor = nextCursor
			if len(events) > 0 {
				s.config.Logger.Debug().
					Int("events", len(events)).
					Msg("Processed events")
			}
		}
	}
}

func (s *YLDSService) queryEvents(cursor *string) ([]SuiEvent, *string, error) {
	// Construct RPC request
	rpcRequest := map[string]interface{}{
		"jsonrpc": "2.0",
		"id":      1,
		"method":  "suix_queryEvents",
		"params": []interface{}{
			map[string]interface{}{
				"Package": s.config.PackageID,
			},
			cursor,
			50,    // limit
			false, // descending order
		},
	}

	reqBody, err := json.Marshal(rpcRequest)
	if err != nil {
		return nil, nil, err
	}

	// Make HTTP request
	resp, err := http.Post(s.config.SuiRPCURL, "application/json", bytes.NewBuffer(reqBody))
	if err != nil {
		return nil, nil, err
	}
	defer resp.Body.Close()

	// Parse response
	var rpcResp SuiRPCResponse
	if err := json.NewDecoder(resp.Body).Decode(&rpcResp); err != nil {
		return nil, nil, err
	}

	if rpcResp.Error != nil {
		return nil, nil, fmt.Errorf("RPC error: %s", rpcResp.Error.Message)
	}

	return rpcResp.Result.Data, rpcResp.Result.NextCursor, nil
}

func (s *YLDSService) processEvent(suiEvent SuiEvent) {
	timestamp, _ := strconv.ParseInt(suiEvent.TimestampMS, 10, 64)
	timestamp = timestamp / 1000 // Convert to seconds

	// Determine event type from EventType field
	eventTypeParts := strings.Split(suiEvent.EventType, "::")
	if len(eventTypeParts) < 3 {
		return
	}

	eventName := eventTypeParts[len(eventTypeParts)-1]

	var yldsEvent YLDSEvent

	switch eventName {
	case "MintFromReceiptEvent":
		if !s.config.TrackMintEvents {
			return
		}
		var mintEvent MintFromReceiptEvent
		if err := json.Unmarshal(suiEvent.ParsedJSON, &mintEvent); err != nil {
			s.config.Logger.Error().Err(err).Msg("Failed to parse mint event")
			return
		}
		mintEvent.Timestamp = timestamp
		mintEvent.SuiTxHash = suiEvent.ID.TxDigest

		yldsEvent = YLDSEvent{
			Type:      "mint",
			Data:      mintEvent,
			Timestamp: timestamp,
			SuiTxHash: suiEvent.ID.TxDigest,
		}

	case "BurnEvent":
		if !s.config.TrackBurnEvents {
			return
		}
		var burnEvent BurnEvent
		if err := json.Unmarshal(suiEvent.ParsedJSON, &burnEvent); err != nil {
			s.config.Logger.Error().Err(err).Msg("Failed to parse burn event")
			return
		}
		burnEvent.Timestamp = timestamp
		burnEvent.SuiTxHash = suiEvent.ID.TxDigest

		yldsEvent = YLDSEvent{
			Type:      "burn",
			Data:      burnEvent,
			Timestamp: timestamp,
			SuiTxHash: suiEvent.ID.TxDigest,
		}

	case "ComplianceEvent":
		if !s.config.TrackComplianceEvents {
			return
		}
		var complianceEvent ComplianceEvent
		if err := json.Unmarshal(suiEvent.ParsedJSON, &complianceEvent); err != nil {
			s.config.Logger.Error().Err(err).Msg("Failed to parse compliance event")
			return
		}
		complianceEvent.Timestamp = timestamp
		complianceEvent.SuiTxHash = suiEvent.ID.TxDigest

		yldsEvent = YLDSEvent{
			Type:      "compliance",
			Data:      complianceEvent,
			Timestamp: timestamp,
			SuiTxHash: suiEvent.ID.TxDigest,
		}

	case "DenyListEvent":
		if !s.config.TrackComplianceEvents {
			return
		}
		var denyEvent DenyListEvent
		if err := json.Unmarshal(suiEvent.ParsedJSON, &denyEvent); err != nil {
			s.config.Logger.Error().Err(err).Msg("Failed to parse deny list event")
			return
		}
		denyEvent.Timestamp = timestamp
		denyEvent.SuiTxHash = suiEvent.ID.TxDigest

		yldsEvent = YLDSEvent{
			Type:      "deny_list",
			Data:      denyEvent,
			Timestamp: timestamp,
			SuiTxHash: suiEvent.ID.TxDigest,
		}

	case "AdminEvent":
		var adminEvent AdminEvent
		if err := json.Unmarshal(suiEvent.ParsedJSON, &adminEvent); err != nil {
			s.config.Logger.Error().Err(err).Msg("Failed to parse admin event")
			return
		}
		adminEvent.Timestamp = timestamp
		adminEvent.SuiTxHash = suiEvent.ID.TxDigest

		yldsEvent = YLDSEvent{
			Type:      "admin",
			Data:      adminEvent,
			Timestamp: timestamp,
			SuiTxHash: suiEvent.ID.TxDigest,
		}

	default:
		// Handle transfer events (these come from Sui system, not our contract)
		if s.config.TrackTransferEvents && strings.Contains(eventName, "Transfer") {
			// Parse transfer event - structure may vary
			var transferData map[string]interface{}
			if err := json.Unmarshal(suiEvent.ParsedJSON, &transferData); err != nil {
				return
			}

			// Create simplified transfer event
			transferEvent := TransferEvent{
				Timestamp: timestamp,
				SuiTxHash: suiEvent.ID.TxDigest,
			}

			// Try to extract transfer details
			if from, ok := transferData["from"].(string); ok {
				transferEvent.From = from
			}
			if to, ok := transferData["to"].(string); ok {
				transferEvent.To = to
			}
			if amount, ok := transferData["amount"].(float64); ok {
				transferEvent.Amount = uint64(amount)
			}

			yldsEvent = YLDSEvent{
				Type:      "transfer",
				Data:      transferEvent,
				Timestamp: timestamp,
				SuiTxHash: suiEvent.ID.TxDigest,
			}
		} else {
			return // Unknown event type
		}
	}

	// Store event
	s.store.Events = append(s.store.Events, yldsEvent)

	// Broadcast to WebSocket clients
	if s.config.EnableWebSocket {
		select {
		case s.broadcast <- yldsEvent:
		default:
			// Channel full, skip broadcasting
		}
	}

	s.config.Logger.Info().
		Str("type", yldsEvent.Type).
		Str("tx_hash", yldsEvent.SuiTxHash).
		Msg("Processed YLDS event")
}
