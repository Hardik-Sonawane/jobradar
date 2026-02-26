package main

import (
	"sync"
	"time"
)

type CacheItem struct {
	Data      []byte
	ExpiresAt int64
}

var (
	cacheMap   = make(map[string]CacheItem)
	cacheMutex sync.RWMutex
)

func SetCache(key string, data []byte, ttl time.Duration) {
	cacheMutex.Lock()
	defer cacheMutex.Unlock()
	cacheMap[key] = CacheItem{
		Data:      data,
		ExpiresAt: time.Now().Add(ttl).Unix(),
	}
}

func GetCache(key string) ([]byte, bool) {
	cacheMutex.RLock()
	defer cacheMutex.RUnlock()
	item, found := cacheMap[key]
	if !found {
		return nil, false
	}
	// Note: We could proactively delete expired items here or in a goroutine
	if time.Now().Unix() > item.ExpiresAt {
		return nil, false // expired
	}
	return item.Data, true
}
