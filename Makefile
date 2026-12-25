API_DIR  := ../hisab-sathi-api
EMULATOR := emulator-5554
# Mac-এর LAN IP (আসল ফোন একই Wi-Fi তে থাকতে হবে)
LAN_IP   := $(shell ipconfig getifaddr en0)
API_PORT := 8080
PROD_API := https://hisabsathibd.vercel.app

.PHONY: help run run-e-l run-e-p run-r-l run-r-p devices web web-run web-deploy

help:
	@echo "make run         - Go সার্ভার চালু (go run .)"
	@echo "make run-e-l     - এমুলেটরে অ্যাপ চালু, লোকাল সার্ভার দিয়ে (http://10.0.2.2:$(API_PORT))"
	@echo "make run-e-p     - এমুলেটরে অ্যাপ চালু, লাইভ API ($(PROD_API)) দিয়ে"
	@echo "make run-r-l     - আসল ফোনে অ্যাপ চালু, লোকাল সার্ভার দিয়ে, Mac-এর LAN IP (ঐচ্ছিক: DEVICE=<id>)"
	@echo "make run-r-p     - আসল ফোনে অ্যাপ চালু, লাইভ API ($(PROD_API)) দিয়ে (ঐচ্ছিক: DEVICE=<id>)"
	@echo "make devices     - ডিভাইসের তালিকা"
	@echo "make web         - ওয়েব বিল্ড (WebAssembly, পুরোনো ব্রাউজারে নিজে থেকে JS) -> build/web"
	@echo "make web-run     - ওয়েব বিল্ড লোকালি চালু (http://localhost:8090)"
	@echo "make web-deploy  - ওয়েব বিল্ড করে https://hisabsathiweb.vercel.app-এ তোলা"

run:
	$(MAKE) -C $(API_DIR) run PORT=$(API_PORT)

run-e-l:
	flutter run -d $(EMULATOR) --dart-define=API_URL=http://10.0.2.2:$(API_PORT)

run-e-p:
	flutter run -d $(EMULATOR) --dart-define=API_URL=$(PROD_API)

# আসল ফোনে localhost কাজ করে না, তাই Mac-এর LAN IP দেওয়া হচ্ছে
run-r-l:
	flutter run $(if $(DEVICE),-d $(DEVICE),) --dart-define=API_URL=http://$(LAN_IP):$(API_PORT)

# লোকাল সার্ভার ছাড়াই, সরাসরি লাইভ (Vercel) API দিয়ে আসল ফোনে টেস্ট
run-r-p:
	flutter run $(if $(DEVICE),-d $(DEVICE),) --dart-define=API_URL=$(PROD_API)

devices:
	flutter devices

# রিলিজ বিল্ডে API নিজে থেকেই লাইভ সার্ভার (lib/core/config.dart)।
# sqflite_common_ffi_web আপডেট করলে আগে: dart run sqflite_common_ffi_web:setup --force
web:
	flutter build web --wasm --release

web-run:
	flutter run -d chrome --wasm --web-port 8090 --dart-define=API_URL=http://localhost:$(API_PORT)

# https://hisabsathiweb.vercel.app — Vercel প্রজেক্ট hisabsathiweb (SofolIT)।
# বিল্ডে build/web মুছে যায়, তাই লিংকের বদলে প্রজেক্ট আইডি দিয়ে পাঠানো হয়।
# build/web-এর vercel.json (web/ থেকে আসে) হেডার আর ক্যাশ ঠিক করে।
WEB_ORG     := team_3x5NXJtngvjg3hIt08dA9T7I
WEB_PROJECT := prj_3oeu0IQPrDRPU7nXYaHPSWTIFAvV
web-deploy: web
	cd build/web && VERCEL_ORG_ID=$(WEB_ORG) VERCEL_PROJECT_ID=$(WEB_PROJECT) vercel deploy --prod --yes
