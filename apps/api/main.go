package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	chi "github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
)

func writeJSON(w http.ResponseWriter, statusCode int, data any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(statusCode)
	json.NewEncoder(w).Encode(data)
}

func Router() http.Handler {
	// Router
	r := chi.NewRouter()

	// Middlewares
	r.Use(middleware.RequestID)
	r.Use(middleware.ClientIPFromRemoteAddr)
	r.Use(middleware.Logger)
	r.Use(middleware.Recoverer)
	r.Use(middleware.Timeout(60 * time.Second))

	// Routes
	r.Route("/api", func(r chi.Router) {
		// v1
		r.Route("/v1", func(r chi.Router) {
			// Health
			r.Get("/health", func(w http.ResponseWriter, r *http.Request) {
				data := struct {
					Status string `json:"status"`
				}{
					Status: "ok",
				}
				writeJSON(w, http.StatusOK, data)
			})
			// Info
			r.Get("/so", func(w http.ResponseWriter, r *http.Request) {
				data := struct{}
				writeJSON(w, http.StatusOK, data)
			})
		})
	})

	return r
}

func App() error {
	// Environment
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// Server
	slog.Info("API Server", "port", port)
	server := http.Server{
		Addr:    fmt.Sprintf(":%s", port),
		Handler: Router(),
	}

	errCh := make(chan error, 1)
	go func() {
		errCh <- server.ListenAndServe()
	}()

	stop := make(chan os.Signal, 1)
	signal.Notify(stop, syscall.SIGTERM, os.Interrupt)
	defer signal.Stop(stop)

	select {
	case err := <-errCh:
		if err != nil && !errors.Is(err, http.ErrServerClosed) {
			return err
		}
	case <-stop:
	}

	shutdownCtx, shutdownCancel := context.WithTimeout(context.Background(), time.Second*15)
	defer shutdownCancel()

	slog.Info("Graceful Shutdown")
	if err := server.Shutdown(shutdownCtx); err != nil {
		return err
	}

	return nil
}

func main() {
	// Logger
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{
		Level: slog.LevelInfo,
	})))

	slog.Info("starting api server")
	if err := App(); err != nil {
		slog.Error("error", "details", err.Error())
		os.Exit(1)
	}
}
